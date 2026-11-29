import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/monitoring_quality.dart';

void main() {
  test('recent physical data receives good quality', () {
    final quality = MonitoringQuality.evaluate(
      dataTimestamp: DateTime.now(),
      isFallback: false,
      hasPhysicalInputs: true,
      comparisonStatus: 'CONCORDANTES',
      officialAlertsUnavailable: false,
    );

    expect(quality.level, MonitoringQualityLevel.good);
    expect(quality.score, greaterThanOrEqualTo(75));
  });

  test('stale fallback data is clearly marked as limited', () {
    final quality = MonitoringQuality.evaluate(
      dataTimestamp: DateTime.now().subtract(const Duration(minutes: 45)),
      isFallback: true,
      hasPhysicalInputs: false,
      comparisonStatus: 'DIVERGENTES',
      officialAlertsUnavailable: true,
    );

    expect(quality.level, MonitoringQualityLevel.unavailable);
    expect(quality.score, lessThan(40));
    expect(quality.detail, contains('fonte alternativa'));
  });
}
