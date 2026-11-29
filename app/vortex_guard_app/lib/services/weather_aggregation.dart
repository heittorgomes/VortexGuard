import 'weather_persistence.dart';

class WeatherAggregate {
  const WeatherAggregate({
    required this.timestamp,
    required this.temperature,
    required this.pressure,
    required this.windSpeed,
    required this.gustSpeed,
    required this.rainRate,
    required this.severeStormRisk,
    required this.sampleCount,
  });

  final DateTime timestamp;
  final double temperature;
  final double pressure;
  final double windSpeed;
  final double gustSpeed;
  final double rainRate;
  final double severeStormRisk;
  final int sampleCount;
}

class WeatherAggregation {
  const WeatherAggregation._();

  static List<WeatherAggregate> aggregate(
    List<WeatherHistoryEntry> entries, {
    required DateTime from,
    required DateTime to,
  }) {
    if (entries.isEmpty || !to.isAfter(from)) return const [];
    final duration = to.difference(from);
    final bucket = duration <= const Duration(hours: 24)
        ? const Duration(minutes: 15)
        : duration <= const Duration(days: 7)
        ? const Duration(hours: 1)
        : const Duration(hours: 6);
    final buckets = <int, List<WeatherHistoryEntry>>{};
    for (final entry in entries) {
      if (entry.timestamp.isBefore(from) || entry.timestamp.isAfter(to)) {
        continue;
      }
      final offset = entry.timestamp.difference(from).inMilliseconds;
      final bucketIndex = offset ~/ bucket.inMilliseconds;
      buckets.putIfAbsent(bucketIndex, () => []).add(entry);
    }
    final result = <WeatherAggregate>[];
    for (final item in buckets.entries) {
      final samples = item.value;
      double average(double Function(WeatherHistoryEntry) selector) {
        return samples.map(selector).reduce((a, b) => a + b) / samples.length;
      }

      result.add(
        WeatherAggregate(
          timestamp: from.add(
            Duration(milliseconds: item.key * bucket.inMilliseconds),
          ),
          temperature: average((entry) => entry.temperature),
          pressure: average((entry) => entry.pressure),
          windSpeed: average((entry) => entry.windSpeed),
          gustSpeed: samples
              .map((entry) => entry.gustSpeed)
              .reduce((a, b) => a > b ? a : b),
          rainRate: average((entry) => entry.rainRate),
          severeStormRisk: samples
              .map((entry) => entry.severeStormRisk)
              .reduce((a, b) => a > b ? a : b),
          sampleCount: samples.length,
        ),
      );
    }
    result.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return result;
  }
}
