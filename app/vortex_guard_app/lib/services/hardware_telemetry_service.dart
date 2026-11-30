import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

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
  /// O broker padrão é local; para usar a nuvem, compile com
  /// `--dart-define=VG_MQTT_HOST=broker.hivemq.com`.
  HardwareTelemetryService({
    this.host = const String.fromEnvironment(
      'VG_MQTT_HOST',
      defaultValue: '127.0.0.1',
    ),
    this.port = const int.fromEnvironment('VG_MQTT_PORT', defaultValue: 1883),
  });

  static const telemetryTopic = 'vortexguard/telemetry';
  static const commandTopicPrefix = 'vortexguard/command/';

  /// Comandos remotos aceitos pelo gateway C (tópico -> payload).
  static const remoteCommands = {
    'buzzer': {'ON', 'OFF'},
    'mode': {'AUTO', 'SILENT'},
    'demo': {'ON', 'OFF'},
  };

  final String host;
  final int port;
  final StreamController<HardwareTelemetry> _telemetryController =
      StreamController<HardwareTelemetry>.broadcast();
  MqttServerClient? _client;

  Stream<HardwareTelemetry> get telemetry => _telemetryController.stream;

  Future<bool> connect() async {
    if (kIsWeb) return false;
    if (_client?.connectionStatus?.state == MqttConnectionState.connected) {
      return true;
    }
    final client = MqttServerClient.withPort(
      host,
      'vortexguard-pro-${DateTime.now().millisecondsSinceEpoch}',
      port,
    );
    client.logging(on: false);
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
      await client.connect();
    } on Object catch (error) {
      debugPrint('MQTT do VortexGuard indisponível: $error');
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
    final client = _client;
    if (allowed == null || !allowed.contains(value) || client == null) {
      return false;
    }
    if (client.connectionStatus?.state != MqttConnectionState.connected) {
      return false;
    }
    final builder = MqttClientPayloadBuilder()..addString(value);
    client.publishMessage(
      '$commandTopicPrefix$command',
      MqttQos.atLeastOnce,
      builder.payload!,
    );
    return true;
  }

  void dispose() {
    _client?.disconnect();
    _telemetryController.close();
  }
}
