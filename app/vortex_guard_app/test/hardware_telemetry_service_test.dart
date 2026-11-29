import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/hardware_telemetry_service.dart';

void main() {
  test('unavailable MQTT broker does not fail startup', () async {
    final service = HardwareTelemetryService(host: '127.0.0.1', port: 1);
    addTearDown(service.dispose);

    expect(await service.connect(), isFalse);
  });
}
