import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/hardware_telemetry_service.dart';

void main() {
  test('public weather build never connects or publishes circuit data', () async {
    if (!HardwareTelemetryService.publicWeatherOnly) return;
    final service = HardwareTelemetryService();
    try {
      expect(await service.connect(), isFalse);
      expect(service.endpoint, isNull);
      expect(service.sendCommand('buzzer', 'ON'), isFalse);
      expect(service.sendSimulatedReading(50, 980), isFalse);
      expect(service.releaseToSensors(), isFalse);
    } finally {
      service.dispose();
    }
  });
}
