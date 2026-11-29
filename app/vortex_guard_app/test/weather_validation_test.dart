import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/weather_validation.dart';

void main() {
  WeatherReading reading({
    double temperature = 24,
    double humidity = 70,
    double pressure = 1013,
    double windSpeed = 20,
    double gustSpeed = 30,
    double windDirection = 180,
    double rainRate = 0,
    double cape = 800,
    double upperWindSpeed = 40,
    double upperWindDirection = 220,
  }) {
    return WeatherReading(
      temperature: temperature,
      humidity: humidity,
      pressure: pressure,
      windSpeed: windSpeed,
      gustSpeed: gustSpeed,
      windDirection: windDirection,
      rainRate: rainRate,
      cape: cape,
      upperWindSpeed: upperWindSpeed,
      upperWindDirection: upperWindDirection,
    );
  }

  test('accepts a physically plausible reading', () {
    expect(WeatherValidation.validate(reading()).isValid, isTrue);
  });

  test('rejects non-finite and out-of-range values', () {
    final result = WeatherValidation.validate(
      reading(humidity: double.nan, pressure: 1200),
    );
    expect(result.isValid, isFalse);
    expect(result.errors, contains('umidade não é um número finito'));
    expect(result.errors, contains('pressão fora do intervalo esperado'));
  });

  test('rejects a gust below sustained wind', () {
    final result = WeatherValidation.validate(
      reading(windSpeed: 40, gustSpeed: 20),
    );
    expect(result.errors, contains('rajada menor que vento sustentado'));
  });
}
