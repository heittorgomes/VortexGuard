import 'dart:convert';

import 'package:http/http.dart' as http;

import 'weather_validation.dart';

class WeatherSourceResult {
  const WeatherSourceResult({
    required this.reading,
    required this.source,
    required this.pressureReference,
    required this.hasPhysicalInputs,
    required this.isFallback,
    required this.comparisonSource,
    required this.comparisonReading,
    required this.comparisonStatus,
  });

  final WeatherReading reading;
  final String source;
  final String pressureReference;
  final bool hasPhysicalInputs;
  final bool isFallback;
  final String? comparisonSource;
  final WeatherReading? comparisonReading;
  final String comparisonStatus;
}

class WeatherSourceService {
  const WeatherSourceService({this._client});

  final http.Client? _client;

  Future<WeatherSourceResult> fetch({
    required double latitude,
    required double longitude,
  }) async {
    Object? primaryError;
    try {
      final primary = await _fetchOpenMeteo(latitude, longitude);
      try {
        final alternative = await _fetchMetNorway(latitude, longitude);
        return _withComparison(primary, alternative);
      } catch (_) {
        return primary;
      }
    } catch (error) {
      primaryError = error;
    }

    try {
      return await _fetchMetNorway(latitude, longitude);
    } catch (fallbackError) {
      throw StateError(
        'Fontes meteorológicas indisponíveis. '
        'Principal: $primaryError. Alternativa: $fallbackError',
      );
    }
  }

  WeatherSourceResult _withComparison(
    WeatherSourceResult primary,
    WeatherSourceResult alternative,
  ) {
    return WeatherSourceResult(
      reading: primary.reading,
      source: primary.source,
      pressureReference: primary.pressureReference,
      hasPhysicalInputs: primary.hasPhysicalInputs,
      isFallback: primary.isFallback,
      comparisonSource: alternative.source,
      comparisonReading: alternative.reading,
      comparisonStatus: _compareReadings(primary.reading, alternative.reading),
    );
  }

  static String _compareReadings(
    WeatherReading primary,
    WeatherReading alternative,
  ) {
    var matches = 0;
    var checked = 0;
    if (_within(primary.temperature, alternative.temperature, 4)) matches++;
    checked++;
    if (_within(primary.humidity, alternative.humidity, 15)) matches++;
    checked++;
    if (_within(primary.windSpeed, alternative.windSpeed, 15)) matches++;
    checked++;
    if (_within(primary.gustSpeed, alternative.gustSpeed, 25)) matches++;
    checked++;
    if (_within(primary.rainRate, alternative.rainRate, 8)) matches++;
    checked++;
    final ratio = matches / checked;
    if (ratio >= 0.8) return 'CONCORDANTES';
    if (ratio >= 0.6) return 'PARCIALMENTE CONCORDANTES';
    return 'DIVERGENTES';
  }

  static bool _within(double left, double right, double tolerance) {
    return (left - right).abs() <= tolerance;
  }

  Future<WeatherSourceResult> _fetchOpenMeteo(
    double latitude,
    double longitude,
  ) async {
    final uri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=$latitude&longitude=$longitude'
      '&current=temperature_2m,relative_humidity_2m,surface_pressure,'
      'wind_speed_10m,wind_gusts_10m,wind_direction_10m,precipitation'
      '&hourly=cape,wind_speed_80m,wind_speed_120m,'
      'wind_direction_10m,wind_direction_80m'
      '&forecast_hours=1&timezone=auto',
    );
    final response = await _get(uri);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final current = data['current'] as Map<String, dynamic>;
    final hourly = data['hourly'] as Map<String, dynamic>?;
    final hourlyCape = _hourlyValue(hourly, 'cape');
    final hourlyWind80 = _hourlyValue(hourly, 'wind_speed_80m');
    final hourlyWind120 = _hourlyValue(hourly, 'wind_speed_120m');
    final hourlyDirection10 = _hourlyValue(hourly, 'wind_direction_10m');
    final hourlyDirection80 = _hourlyValue(hourly, 'wind_direction_80m');
    final hasWind80Data =
        hourly?['wind_speed_80m'] is List &&
        hourly?['wind_direction_80m'] is List &&
        hourlyWind80 > 0;
    final reading = WeatherReading(
      temperature: _number(current, 'temperature_2m'),
      humidity: _number(current, 'relative_humidity_2m'),
      pressure: _number(current, 'surface_pressure'),
      windSpeed: _number(current, 'wind_speed_10m'),
      gustSpeed: _number(current, 'wind_gusts_10m'),
      windDirection:
          (current['wind_direction_10m'] as num?)?.toDouble() ??
          hourlyDirection10,
      rainRate: _number(current, 'precipitation'),
      cape: hourlyCape,
      upperWindSpeed: hourlyWind80 > 0 ? hourlyWind80 : hourlyWind120,
      upperWindDirection: hourlyDirection80,
    );
    _validate(reading);
    return WeatherSourceResult(
      reading: reading,
      source: 'Open-Meteo • modelo meteorológico',
      pressureReference: 'superfície',
      hasPhysicalInputs: hasWind80Data,
      isFallback: false,
      comparisonSource: null,
      comparisonReading: null,
      comparisonStatus: 'SEM COMPARAÇÃO',
    );
  }

  Future<WeatherSourceResult> _fetchMetNorway(
    double latitude,
    double longitude,
  ) async {
    final uri = Uri.parse(
      'https://api.met.no/weatherapi/locationforecast/2.0/compact'
      '?lat=$latitude&lon=$longitude',
    );
    final response = await _get(
      uri,
      headers: const {
        'User-Agent': 'VortexGuard/1.0 (meteorological monitoring app)',
      },
    );
    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final series = payload['properties']?['timeseries'] as List?;
    final first = series != null && series.isNotEmpty ? series.first : null;
    final details = first?['data']?['instant']?['details'];
    if (details is! Map<String, dynamic>) {
      throw const FormatException('MET Norway não retornou detalhes atuais');
    }
    final nextHour = first?['data']?['next_1_hours']?['details'];
    final wind = _number(details, 'wind_speed');
    final reading = WeatherReading(
      temperature: _number(details, 'air_temperature'),
      humidity: _number(details, 'relative_humidity'),
      pressure: _number(details, 'air_pressure_at_sea_level'),
      windSpeed: wind,
      gustSpeed: _number(details, 'wind_speed_of_gust', fallback: wind),
      windDirection: _number(details, 'wind_from_direction'),
      rainRate: nextHour is Map<String, dynamic>
          ? _number(nextHour, 'precipitation_amount', fallback: 0)
          : 0,
      cape: 0,
      upperWindSpeed: 0,
      upperWindDirection: 0,
    );
    _validate(reading);
    return WeatherSourceResult(
      reading: reading,
      source: 'MET Norway • previsão numérica alternativa',
      pressureReference: 'nível do mar',
      hasPhysicalInputs: false,
      isFallback: true,
      comparisonSource: null,
      comparisonReading: null,
      comparisonStatus: 'SEM COMPARAÇÃO',
    );
  }

  Future<http.Response> _get(Uri uri, {Map<String, String>? headers}) async {
    final response = await (_client ?? http.Client())
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw StateError('HTTP ${response.statusCode} em $uri');
    }
    return response;
  }

  static double _number(
    Map<String, dynamic> values,
    String key, {
    double? fallback,
  }) {
    final value = values[key];
    if (value is num) return value.toDouble();
    if (fallback != null) return fallback;
    throw FormatException('Campo meteorológico ausente: $key');
  }

  static double _hourlyValue(Map<String, dynamic>? hourly, String key) {
    final values = hourly?[key];
    if (values is List && values.isNotEmpty && values.first is num) {
      return (values.first as num).toDouble();
    }
    return 0;
  }

  static void _validate(WeatherReading reading) {
    final result = WeatherValidation.validate(reading);
    if (!result.isValid) {
      throw StateError('Leitura rejeitada: ${result.errors.join('; ')}');
    }
  }
}
