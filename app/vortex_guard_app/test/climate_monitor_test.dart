import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/climate_monitor_service.dart';

void main() {
  test('24 hour window excludes stale samples', () {
    final now = DateTime(2026, 11, 20, 12);
    final samples = [
      ClimateSample(
        timestamp: now.subtract(const Duration(hours: 25)),
        temperature: 20,
        humidity: 80,
        pressure: 1008,
        windSpeed: 10,
        gustSpeed: 15,
        rainRate: 1,
      ),
      ClimateSample(
        timestamp: now.subtract(const Duration(hours: 2)),
        temperature: 24,
        humidity: 70,
        pressure: 1012,
        windSpeed: 18,
        gustSpeed: 25,
        rainRate: 2,
      ),
    ];

    final retained = ClimateMonitorService.prune(samples, now);
    final summary = ClimateMonitorService.summarize(retained);

    expect(retained, hasLength(1));
    expect(summary.sampleCount, 1);
    expect(summary.maximumTemperature, 24);
  });
}
