import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/hardware_telemetry_service.dart';

void main() {
  test('unavailable MQTT broker does not fail startup', () async {
    final service = HardwareTelemetryService(host: '127.0.0.1', port: 1);
    addTearDown(service.dispose);

    expect(await service.connect(), isFalse);
  });

  test('remote command is not sent without MQTT connection', () {
    final service = HardwareTelemetryService(host: '127.0.0.1', port: 1);
    addTearDown(service.dispose);

    expect(service.sendCommand('buzzer', 'OFF'), isFalse);
  });

  test('only known remote commands are accepted', () {
    expect(HardwareTelemetryService.remoteCommands['buzzer'], contains('OFF'));
    expect(HardwareTelemetryService.remoteCommands['demo'], contains('ON'));
    expect(
      HardwareTelemetryService.remoteCommands.containsKey('reset'),
      isFalse,
    );
  });

  test('parses a telemetry frame from the ATmega', () {
    final telemetry = HardwareTelemetry.fromLine(
      'VG,vento=118,pressao=948,queda=12,alerta=PERIGO,confianca=80,'
      'rota=EVITAR_AREA,escudo=ABRIGAR,janela_s=30,buzzer=1,fonte=ADC',
    );

    expect(telemetry, isNotNull);
    expect(telemetry!.windKmh, 118);
    expect(telemetry.pressureHpa, 948);
    expect(telemetry.alert, 'PERIGO');
    expect(telemetry.source, 'ADC');
  });

  test('ignores lines that are not telemetry', () {
    expect(HardwareTelemetry.fromLine('ACK,DATA'), isNull);
  });
}
