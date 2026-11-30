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

  test('simulator payload matches the format the gateway accepts', () {
    expect(
      HardwareTelemetryService.simulatedReadingPayload(85, 970),
      'vento=85,pressao=970',
    );
  });

  test('simulator payload is clamped to the firmware ranges', () {
    expect(
      HardwareTelemetryService.simulatedReadingPayload(200, 800),
      'vento=150,pressao=900',
    );
    expect(
      HardwareTelemetryService.simulatedReadingPayload(-5, 1200),
      'vento=0,pressao=1100',
    );
  });

  test('simulator is not sent without MQTT connection', () {
    final service = HardwareTelemetryService(host: '127.0.0.1', port: 1);
    addTearDown(service.dispose);

    expect(service.sendSimulatedReading(85, 970), isFalse);
    expect(service.releaseToSensors(), isFalse);
  });

  test('parses a frame driven by the app simulator (fonte=RXD)', () {
    final telemetry = HardwareTelemetry.fromLine(
      'VG,vento=85,pressao=970,queda=0,alerta=PREVISAO,confianca=60,'
      'rota=MONITORAR,escudo=ANTECIPAR,janela_s=60,buzzer=1,fonte=RXD',
    );

    expect(telemetry!.source, 'RXD');
    expect(telemetry.alert, 'PREVISAO');
  });

  test('ignores lines that are not telemetry', () {
    expect(HardwareTelemetry.fromLine('ACK,DATA'), isNull);
  });
}
