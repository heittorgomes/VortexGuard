class WeatherReading {
  const WeatherReading({
    required this.temperature,
    required this.humidity,
    required this.pressure,
    required this.windSpeed,
    required this.gustSpeed,
    required this.windDirection,
    required this.rainRate,
    required this.cape,
    required this.upperWindSpeed,
    required this.upperWindDirection,
  });

  final double temperature;
  final double humidity;
  final double pressure;
  final double windSpeed;
  final double gustSpeed;
  final double windDirection;
  final double rainRate;
  final double cape;
  final double upperWindSpeed;
  final double upperWindDirection;
}

class WeatherValidationResult {
  const WeatherValidationResult.valid(this.reading)
    : isValid = true,
      errors = const <String>[];

  const WeatherValidationResult.invalid(this.errors)
    : isValid = false,
      reading = null;

  final bool isValid;
  final WeatherReading? reading;
  final List<String> errors;
}

class WeatherValidation {
  const WeatherValidation._();

  static WeatherValidationResult validate(WeatherReading reading) {
    final values = <String, double>{
      'temperatura': reading.temperature,
      'umidade': reading.humidity,
      'pressão': reading.pressure,
      'vento': reading.windSpeed,
      'rajada': reading.gustSpeed,
      'direção do vento': reading.windDirection,
      'precipitação': reading.rainRate,
      'CAPE': reading.cape,
      'vento em altitude': reading.upperWindSpeed,
      'direção em altitude': reading.upperWindDirection,
    };
    final errors = <String>[];
    for (final entry in values.entries) {
      if (!entry.value.isFinite) {
        errors.add('${entry.key} não é um número finito');
      }
    }
    _checkRange(errors, 'temperatura', reading.temperature, -90, 65);
    _checkRange(errors, 'umidade', reading.humidity, 0, 100);
    _checkRange(errors, 'pressão', reading.pressure, 800, 1100);
    _checkRange(errors, 'vento', reading.windSpeed, 0, 400);
    _checkRange(errors, 'rajada', reading.gustSpeed, 0, 500);
    _checkRange(errors, 'direção do vento', reading.windDirection, 0, 360);
    _checkRange(errors, 'precipitação', reading.rainRate, 0, 500);
    _checkRange(errors, 'CAPE', reading.cape, 0, 10000);
    _checkRange(errors, 'vento em altitude', reading.upperWindSpeed, 0, 500);
    _checkRange(
      errors,
      'direção em altitude',
      reading.upperWindDirection,
      0,
      360,
    );
    if (reading.gustSpeed + 0.5 < reading.windSpeed) {
      errors.add('rajada menor que vento sustentado');
    }
    return errors.isEmpty
        ? WeatherValidationResult.valid(reading)
        : WeatherValidationResult.invalid(List.unmodifiable(errors));
  }

  static void _checkRange(
    List<String> errors,
    String name,
    double value,
    double minimum,
    double maximum,
  ) {
    if (value.isFinite && (value < minimum || value > maximum)) {
      errors.add('$name fora do intervalo esperado');
    }
  }
}
