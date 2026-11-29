import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/weather_aggregation.dart';
import 'package:vortex_guard_app/services/weather_persistence.dart';

void main() {
  WeatherHistoryEntry entry(DateTime time, double temperature) {
    return WeatherHistoryEntry(
      timestamp: time,
      source: 'Open-Meteo',
      location: 'São Paulo',
      latitude: -23.5,
      longitude: -46.6,
      temperature: temperature,
      humidity: 70,
      pressure: 1013,
      windSpeed: 20,
      gustSpeed: 30,
      windDirection: 180,
      rainRate: 0,
      dewPoint: 18,
      cape: 500,
      upperWindSpeed: 40,
      upperWindDirection: 200,
      verticalShear: 10,
      pressureTrend3h: 0,
      severeStormRisk: temperature,
      rotationPotential: 0,
      alertLevel: 0,
      hasPhysicalInputs: true,
    );
  }

  test('aggregates real samples without filling missing buckets', () {
    final from = DateTime(2026, 1, 1);
    final result = WeatherAggregation.aggregate(
      [
        entry(from.add(const Duration(minutes: 1)), 20),
        entry(from.add(const Duration(minutes: 5)), 24),
        entry(from.add(const Duration(hours: 2)), 40),
      ],
      from: from,
      to: from.add(const Duration(hours: 6)),
    );

    expect(result, hasLength(2));
    expect(result.first.temperature, 22);
    expect(result.first.sampleCount, 2);
    expect(result.last.temperature, 40);
  });
}
