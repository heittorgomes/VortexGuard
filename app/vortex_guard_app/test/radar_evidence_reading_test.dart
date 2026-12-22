import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/radar_evidence_reading.dart';

void main() {
  final now = DateTime.utc(2026, 12, 22, 3);
  RadarEvidenceReading reading({
    double score = 45,
    double lat = -18,
    String source = 'Open-Meteo',
    DateTime? receivedAt,
  }) => RadarEvidenceReading(
    latitude: lat, longitude: -49, source: source,
    receivedAt: receivedAt ?? now, score: score,
  );

  test('only a fresh, valid, sufficient index can be marked', () {
    expect(reading().shouldMark(now), isTrue);
    expect(reading(score: 24).shouldMark(now), isFalse);
    expect(reading(score: 24).isCurrent(now), isTrue);
    expect(reading(source: '').shouldMark(now), isFalse);
    expect(reading(lat: 100).shouldMark(now), isFalse);
    expect(reading(score: double.nan).shouldMark(now), isFalse);
    expect(reading(receivedAt: now.add(const Duration(seconds: 1)))
        .shouldMark(now), isFalse);
    expect(reading(receivedAt: now.subtract(const Duration(minutes: 10)))
        .shouldMark(now), isFalse);
  });
}
