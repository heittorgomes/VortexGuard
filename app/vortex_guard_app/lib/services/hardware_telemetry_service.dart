import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import 'mqtt_endpoint.dart';

class HardwareTelemetry {
  const HardwareTelemetry({
    required this.receivedAt,
    required this.windKmh,
    required this.pressureHpa,
    required this.pressureDropHpa,
    required this.alert,
    required this.confidence,
    required this.route,
    required this.shield,
    required this.reactionWindowSeconds,
    required this.buzzerEnabled,
    required this.source,
  });

  final DateTime receivedAt;
  final double windKmh;
  final double pressureHpa;
  final double pressureDropHpa;
  final String alert;
  final int confidence;
  final String route;
  final String shield;
  final int reactionWindowSeconds;
  final bool buzzerEnabled;
  final String source;

  static HardwareTelemetry? fromLine(String line) {
    if (!line.startsWith('VG,')) return null;
    final fields = <String, String>{};
    for (final field in line.substring(3).split(',')) {
      final separator = field.indexOf('=');
      if (separator <= 0) continue;
      fields[field.substring(0, separator)] = field.substring(separator + 1);
    }

    final wind = double.tryParse(fields['vento'] ?? '');
    final pressure = double.tryParse(fields['pressao'] ?? '');
    final pressureDrop = double.tryParse(fields['queda'] ?? '');
    final confidence = int.tryParse(fields['confianca'] ?? '');
    final reactionWindow = int.tryParse(fields['janela_s'] ?? '');
    if (wind == null ||
        pressure == null ||
        pressureDrop == null ||
        confidence == null ||
        reactionWindow == null) {
      return null;
    }
    return HardwareTelemetry(
      receivedAt: DateTime.now(),
      windKmh: wind,
      pressureHpa: pressure,
      pressureDropHpa: pressureDrop,
      alert: fields['alerta'] ?? 'DESCONHECIDO',
      confidence: confidence,
      route: fields['rota'] ?? 'INDEFINIDA',
      shield: fields['escudo'] ?? 'OBSERVAR',
      reactionWindowSeconds: reactionWindow,
      buzzerEnabled: fields['buzzer'] == '1',
      source: fields['fonte'] ?? 'DESCONHECIDA',
    );
  }
}

class HardwareTelemetryService {
  /// Public Android builds must never connect to the shared MQTT circuit.
  static const publicWeatherOnly = bool.fromEnvironment('VG_PUBLIC_WEATHER_ONLY');

  /// Sem configuração, usa a demonstração pública (`broker.hivemq.com:1883`),
  /// a mesma do gateway C. Para um broker privado com TLS, defina
  /// `VG_MQTT_HOST` (compilação ou ambiente) e passe usuário e senha em
  /// [connect] ou pelas variáveis de ambiente `VG_MQTT_USERNAME` e
  /// `VG_MQTT_PASSWORD`. Veja [MqttEndpoint].
  HardwareTelemetryService({
    this.host = const String.fromEnvironment('VG_MQTT_HOST'),
    this.port = const int.fromEnvironment('VG_MQTT_PORT'),
  });

  static const telemetryTopic = 'vortexguard/telemetry';
  static const commandTopicPrefix = 'vortexguard/command/';

  /// Comandos remotos aceitos pelo gateway C (tópico -> payload).
  static const remoteCommands = {
    'buzzer': {'ON', 'OFF'},
    'mode': {'AUTO', 'SILENT'},
    'demo': {'ON', 'OFF'},
    'sensor': {'LOCAL'},
  };

  /// Faixas aceitas pelo firmware do ATmega para leituras recebidas (RXD).
  static const minSimWindKmh = 0;
  static const maxSimWindKmh = 150;
  static const minSimPressureHpa = 900;
  static const maxSimPressureHpa = 1100;

  /// Payload do simulador: o gateway envia esta linha ao ATmega pela serial.
  static String simulatedReadingPayload(int windKmh, int pressureHpa) {
    final wind = windKmh.clamp(minSimWindKmh, maxSimWindKmh);
    final pressure = pressureHpa.clamp(minSimPressureHpa, maxSimPressureHpa);
    return 'vento=$wind,pressao=$pressure';
  }

  final String host;
  final int port;
  final StreamController<HardwareTelemetry> _telemetryController =
      StreamController<HardwareTelemetry>.broadcast();
  MqttServerClient? _client;

  Stream<HardwareTelemetry> get telemetry => _telemetryController.stream;

  /// Endpoint em uso depois de [connect]; `null` antes ou se a configuração
  /// foi recusada.
  MqttEndpoint? endpoint;

  static String? _env(String name) {
    if (kIsWeb) return null;
    final value = Platform.environment[name];
    return value == null || value.isEmpty ? null : value;
  }

  Future<bool> connect({String? username, String? password}) async {
    if (kIsWeb || publicWeatherOnly) return false;
    if (_client?.connectionStatus?.state == MqttConnectionState.connected) {
      return true;
    }
    final resolved = MqttEndpoint.resolve(
      host: host.isNotEmpty ? host : (_env('VG_MQTT_HOST') ?? ''),
      port: port,
      username: username ?? _env('VG_MQTT_USERNAME'),
      password: password ?? _env('VG_MQTT_PASSWORD'),
    );
    endpoint = resolved;
    if (resolved == null) {
      debugPrint('Configuração MQTT do VortexGuard recusada.');
      return false;
    }
    final client = MqttServerClient.withPort(
      resolved.host,
      'vortexguard-pro-${DateTime.now().millisecondsSinceEpoch}',
      resolved.port,
    );
    client.logging(on: false);
    if (resolved.isSecure) {
      client.secure = true;
      // Certificado inválido ou nome de servidor diferente: recusa.
      client.onBadCertificate = (_) => false;
    }
    // MQTT 3.1.1: o padrão da biblioteca (3.1) não é aceito por brokers em nuvem.
    client.setProtocolV311();
    client.keepAlivePeriod = 30;
    client.connectTimeoutPeriod = 5000;
    client.autoReconnect = true;
    // Sem "will": uma QoS de will sem tópico gera um CONNECT inválido, que o
    // broker em nuvem descarta sem responder.
    client.connectionMessage = MqttConnectMessage()
        .withClientIdentifier(client.clientIdentifier)
        .startClean();
    try {
      await client.connect(resolved.username, resolved.password);
    } on Object {
      debugPrint('MQTT do VortexGuard indisponível.');
      client.disconnect();
      return false;
    }
    if (client.connectionStatus?.state != MqttConnectionState.connected) {
      client.disconnect();
      return false;
    }
    client.subscribe(telemetryTopic, MqttQos.atLeastOnce);
    client.updates?.listen(_handleUpdates);
    _client = client;
    return true;
  }

  void _handleUpdates(List<MqttReceivedMessage<MqttMessage>> messages) {
    for (final message in messages) {
      if (message.topic != telemetryTopic || message.payload is! MqttPublishMessage) continue;
      final publishMessage = message.payload as MqttPublishMessage;
      final text = MqttPublishPayload.bytesToStringAsString(
        publishMessage.payload.message,
      );
      final telemetry = HardwareTelemetry.fromLine(text.trim());
      if (telemetry != null && !_telemetryController.isClosed) {
        _telemetryController.add(telemetry);
      }
    }
  }

  /// Publica um comando remoto (ex.: `buzzer`/`OFF`). O gateway no PC
  /// recebe pelo broker e envia `CMD,...` ao ATmega pela porta serial.
  bool sendCommand(String command, String value) {
    final allowed = remoteCommands[command];
    if (allowed == null || !allowed.contains(value)) return false;
    return _publish('$commandTopicPrefix$command', value);
  }

  /// Simulador do app: envia vento e pressão ao circuito (o ATmega passa ao
  /// modo RXD e o LCD mostra "A"). Deve ser repetido a cada segundo; sem
  /// novas leituras o firmware volta sozinho aos potenciômetros.
  bool sendSimulatedReading(int windKmh, int pressureHpa) => _publish(
    '${commandTopicPrefix}data',
    simulatedReadingPayload(windKmh, pressureHpa),
    qos: MqttQos.atMostOnce,
  );

  /// Devolve o circuito aos potenciômetros.
  bool releaseToSensors() => sendCommand('sensor', 'LOCAL');

  bool _publish(
    String topic,
    String payload, {
    MqttQos qos = MqttQos.atLeastOnce,
  }) {
    if (publicWeatherOnly) return false;
    final client = _client;
    if (client == null ||
        client.connectionStatus?.state != MqttConnectionState.connected) {
      return false;
    }
    final builder = MqttClientPayloadBuilder()..addString(payload);
    client.publishMessage(topic, qos, builder.payload!);
    return true;
  }

  void dispose() {
    _client?.disconnect();
    _telemetryController.close();
  }
}
