class ClimateSample {
  const ClimateSample({
    required this.timestamp,
    required this.temperature,
    required this.humidity,
    required this.pressure,
    required this.windSpeed,
    required this.gustSpeed,
    required this.rainRate,
  });

  final DateTime timestamp;
  final double temperature;
  final double humidity;
  final double pressure;
  final double windSpeed;
  final double gustSpeed;
  final double rainRate;
}

class ClimateMonitorSummary {
  const ClimateMonitorSummary({
    required this.sampleCount,
    required this.minimumTemperature,
    required this.maximumTemperature,
    required this.minimumPressure,
    required this.maximumPressure,
    required this.maximumWindSpeed,
    required this.maximumGustSpeed,
    required this.totalRain,
  });

  final int sampleCount;
  final double? minimumTemperature;
  final double? maximumTemperature;
  final double? minimumPressure;
  final double? maximumPressure;
  final double? maximumWindSpeed;
  final double? maximumGustSpeed;
  final double totalRain;
}

class ClimateMonitorService {
  const ClimateMonitorService._();

  static const window = Duration(hours: 24);

  static List<ClimateSample> prune(List<ClimateSample> samples, DateTime now) {
    return samples
        .where((sample) => now.difference(sample.timestamp) <= window)
        .toList(growable: true);
  }

  static ClimateMonitorSummary summarize(List<ClimateSample> samples) {
    if (samples.isEmpty) {
      return const ClimateMonitorSummary(
        sampleCount: 0,
        minimumTemperature: null,
        maximumTemperature: null,
        minimumPressure: null,
        maximumPressure: null,
        maximumWindSpeed: null,
        maximumGustSpeed: null,
        totalRain: 0,
      );
    }
    return ClimateMonitorSummary(
      sampleCount: samples.length,
      minimumTemperature: samples
          .map((sample) => sample.temperature)
          .reduce((a, b) => a < b ? a : b),
      maximumTemperature: samples
          .map((sample) => sample.temperature)
          .reduce((a, b) => a > b ? a : b),
      minimumPressure: samples
          .map((sample) => sample.pressure)
          .reduce((a, b) => a < b ? a : b),
      maximumPressure: samples
          .map((sample) => sample.pressure)
          .reduce((a, b) => a > b ? a : b),
      maximumWindSpeed: samples
          .map((sample) => sample.windSpeed)
          .reduce((a, b) => a > b ? a : b),
      maximumGustSpeed: samples
          .map((sample) => sample.gustSpeed)
          .reduce((a, b) => a > b ? a : b),
      totalRain: samples.fold(0, (sum, sample) => sum + sample.rainRate),
    );
  }
}
