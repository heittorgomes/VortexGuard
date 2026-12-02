import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/mqtt_endpoint.dart';

void main() {
  group('MqttEndpoint.resolve', () {
    test('sem configuração usa a demonstração pública', () {
      final e = MqttEndpoint.resolve()!;
      expect(e.mode, MqttMode.publicDemo);
      expect(e.host, 'broker.hivemq.com');
      expect(e.port, 1883);
      expect(e.isSecure, isFalse);
    });

    test('broker local sem TLS continua aceito', () {
      final e = MqttEndpoint.resolve(host: '127.0.0.1', port: 1883)!;
      expect(e.mode, MqttMode.publicDemo);
      expect(e.host, '127.0.0.1');
    });

    test('host remoto sem credenciais é recusado (sem MQTT aberto na rede)', () {
      expect(MqttEndpoint.resolve(host: 'mqtt.exemplo.com'), isNull);
    });

    test('credenciais completas ativam o modo seguro na porta 8883', () {
      final e = MqttEndpoint.resolve(
        host: 'mqtt.exemplo.com',
        username: 'operador',
        password: 'segredo',
      )!;
      expect(e.mode, MqttMode.secure);
      expect(e.port, 8883);
      expect(e.username, 'operador');
    });

    test('credenciais parciais são recusadas', () {
      expect(
        MqttEndpoint.resolve(host: 'mqtt.exemplo.com', username: 'operador'),
        isNull,
      );
      expect(
        MqttEndpoint.resolve(host: 'mqtt.exemplo.com', password: 'segredo'),
        isNull,
      );
    });

    test('credenciais no broker público são recusadas', () {
      expect(
        MqttEndpoint.resolve(
          host: 'broker.hivemq.com',
          username: 'u',
          password: 'p',
        ),
        isNull,
      );
    });

    test('modo seguro exige a porta 8883', () {
      expect(
        MqttEndpoint.resolve(
          host: 'mqtt.exemplo.com',
          port: 1883,
          username: 'u',
          password: 'p',
        ),
        isNull,
      );
    });

    test('modo seguro exige host', () {
      expect(MqttEndpoint.resolve(username: 'u', password: 'p'), isNull);
    });
  });
}
