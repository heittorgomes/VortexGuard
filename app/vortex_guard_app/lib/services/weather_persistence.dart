import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WeatherReport {
  const WeatherReport({
    required this.id,
    required this.timestamp,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.type,
    required this.note,
    required this.source,
  });

  final String id;
  final DateTime timestamp;
  final String location;
  final double? latitude;
  final double? longitude;
  final String type;
  final String note;
  final String source;

  Map<String, dynamic> toJson() => {
    'id': id,
    'timestamp': timestamp.toIso8601String(),
    'location': location,
    'latitude': latitude,
    'longitude': longitude,
    'type': type,
    'note': note,
    'source': source,
  };

  static WeatherReport? fromJson(Map<String, dynamic> json) {
    final timestamp = DateTime.tryParse(json['timestamp'] as String? ?? '');
    final type = json['type'] as String?;
    if (timestamp == null || type == null || type.isEmpty) return null;
    return WeatherReport(
      id: json['id'] as String? ?? timestamp.toIso8601String(),
      timestamp: timestamp,
      location: json['location'] as String? ?? 'Local desconhecido',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      type: type,
      note: json['note'] as String? ?? '',
      source: json['source'] as String? ?? 'Relato local',
    );
  }
}

class WeatherHistoryEntry {
  const WeatherHistoryEntry({
    required this.timestamp,
    required this.source,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.temperature,
    required this.humidity,
    required this.pressure,
    required this.windSpeed,
    required this.gustSpeed,
    required this.windDirection,
    required this.rainRate,
    required this.dewPoint,
    required this.cape,
    required this.upperWindSpeed,
    required this.upperWindDirection,
    required this.verticalShear,
    required this.pressureTrend3h,
    required this.severeStormRisk,
    required this.rotationPotential,
    required this.alertLevel,
    required this.hasPhysicalInputs,
  });

  final DateTime timestamp;
  final String source;
  final String location;
  final double? latitude;
  final double? longitude;
  final double temperature;
  final double humidity;
  final double pressure;
  final double windSpeed;
  final double gustSpeed;
  final double windDirection;
  final double rainRate;
  final double dewPoint;
  final double cape;
  final double upperWindSpeed;
  final double upperWindDirection;
  final double verticalShear;
  final double pressureTrend3h;
  final double severeStormRisk;
  final double rotationPotential;
  final int alertLevel;
  final bool hasPhysicalInputs;

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'source': source,
    'location': location,
    'latitude': latitude,
    'longitude': longitude,
    'temperature': temperature,
    'humidity': humidity,
    'pressure': pressure,
    'windSpeed': windSpeed,
    'gustSpeed': gustSpeed,
    'windDirection': windDirection,
    'rainRate': rainRate,
    'dewPoint': dewPoint,
    'cape': cape,
    'upperWindSpeed': upperWindSpeed,
    'upperWindDirection': upperWindDirection,
    'verticalShear': verticalShear,
    'pressureTrend3h': pressureTrend3h,
    'severeStormRisk': severeStormRisk,
    'rotationPotential': rotationPotential,
    'alertLevel': alertLevel,
    'hasPhysicalInputs': hasPhysicalInputs,
  };

  static WeatherHistoryEntry? fromJson(Map<String, dynamic> json) {
    final timestamp = DateTime.tryParse(json['timestamp'] as String? ?? '');
    final values = <String>[
      'temperature',
      'humidity',
      'pressure',
      'windSpeed',
      'gustSpeed',
      'windDirection',
      'rainRate',
      'dewPoint',
      'cape',
      'upperWindSpeed',
      'upperWindDirection',
      'verticalShear',
      'pressureTrend3h',
      'severeStormRisk',
      'rotationPotential',
    ];
    if (timestamp == null || values.any((key) => json[key] is! num)) {
      return null;
    }
    return WeatherHistoryEntry(
      timestamp: timestamp,
      source: json['source'] as String? ?? 'Fonte desconhecida',
      location: json['location'] as String? ?? 'Local desconhecido',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      temperature: (json['temperature'] as num).toDouble(),
      humidity: (json['humidity'] as num).toDouble(),
      pressure: (json['pressure'] as num).toDouble(),
      windSpeed: (json['windSpeed'] as num).toDouble(),
      gustSpeed: (json['gustSpeed'] as num).toDouble(),
      windDirection: (json['windDirection'] as num).toDouble(),
      rainRate: (json['rainRate'] as num).toDouble(),
      dewPoint: (json['dewPoint'] as num).toDouble(),
      cape: (json['cape'] as num).toDouble(),
      upperWindSpeed: (json['upperWindSpeed'] as num).toDouble(),
      upperWindDirection: (json['upperWindDirection'] as num).toDouble(),
      verticalShear: (json['verticalShear'] as num).toDouble(),
      pressureTrend3h: (json['pressureTrend3h'] as num).toDouble(),
      severeStormRisk: (json['severeStormRisk'] as num).toDouble(),
      rotationPotential: (json['rotationPotential'] as num).toDouble(),
      alertLevel: (json['alertLevel'] as num?)?.toInt() ?? 0,
      hasPhysicalInputs: json['hasPhysicalInputs'] == true,
    );
  }
}

class WeatherPersistence {
  static const _storageKey = 'vortexguard.weather_state.v1';
  static const _historyKey = 'vortexguard.weather_history.v1';
  static const _alertHistoryKey = 'vortexguard.alert_history.v1';
  static const _reportHistoryKey = 'vortexguard.report_history.v1';
  static const _maxHistoryEntries = 10000;
  static const _maxAlertHistoryEntries = 500;
  static const _maxReportHistoryEntries = 500;

  Future<Map<String, dynamic>?> load() async {
    final preferences = await SharedPreferences.getInstance();
    return _decodeMap(preferences.getString(_storageKey));
  }

  Future<List<WeatherHistoryEntry>> loadHistory({
    DateTime? from,
    DateTime? to,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final decoded = _decodeList(preferences.getString(_historyKey));
    return decoded
        .map(WeatherHistoryEntry.fromJson)
        .whereType<WeatherHistoryEntry>()
        .where((entry) {
          return (from == null || !entry.timestamp.isBefore(from)) &&
              (to == null || !entry.timestamp.isAfter(to));
        })
        .toList(growable: false);
  }

  Future<void> appendHistory(WeatherHistoryEntry entry) async {
    final preferences = await SharedPreferences.getInstance();
    final history = _decodeList(preferences.getString(_historyKey));
    history.add(entry.toJson());
    if (history.length > _maxHistoryEntries) {
      history.removeRange(0, history.length - _maxHistoryEntries);
    }
    await _write(preferences, _historyKey, history);
  }

  Future<List<Map<String, dynamic>>> loadAlertHistory() async {
    final preferences = await SharedPreferences.getInstance();
    return _decodeList(preferences.getString(_alertHistoryKey));
  }

  Future<void> appendAlertSnapshot({
    required DateTime timestamp,
    required String location,
    required List<Map<String, dynamic>> alerts,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final history = _decodeList(preferences.getString(_alertHistoryKey));
    history.add({
      'timestamp': timestamp.toIso8601String(),
      'location': location,
      'alerts': alerts,
    });
    if (history.length > _maxAlertHistoryEntries) {
      history.removeRange(0, history.length - _maxAlertHistoryEntries);
    }
    await _write(preferences, _alertHistoryKey, history);
  }

  Future<List<WeatherReport>> loadReports() async {
    final preferences = await SharedPreferences.getInstance();
    return _decodeList(preferences.getString(_reportHistoryKey))
        .map(WeatherReport.fromJson)
        .whereType<WeatherReport>()
        .toList(growable: false);
  }

  Future<void> appendReport(WeatherReport report) async {
    final preferences = await SharedPreferences.getInstance();
    final reports = _decodeList(preferences.getString(_reportHistoryKey));
    reports.add(report.toJson());
    if (reports.length > _maxReportHistoryEntries) {
      reports.removeRange(0, reports.length - _maxReportHistoryEntries);
    }
    await _write(preferences, _reportHistoryKey, reports);
  }

  Future<void> pruneOlderThan({
    Duration historyRetention = const Duration(days: 7),
    Duration alertRetention = const Duration(days: 30),
    Duration reportRetention = const Duration(days: 30),
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final historyCutoff = now.subtract(historyRetention);
    final alertCutoff = now.subtract(alertRetention);
    final reportCutoff = now.subtract(reportRetention);

    final history = _decodeList(preferences.getString(_historyKey)).where((
      entry,
    ) {
      final timestamp = DateTime.tryParse(entry['timestamp'] as String? ?? '');
      return timestamp != null && !timestamp.isBefore(historyCutoff);
    }).toList();
    final alerts = _decodeList(preferences.getString(_alertHistoryKey)).where((
      entry,
    ) {
      final timestamp = DateTime.tryParse(entry['timestamp'] as String? ?? '');
      return timestamp != null && !timestamp.isBefore(alertCutoff);
    }).toList();
    final reports = _decodeList(preferences.getString(_reportHistoryKey))
        .where((entry) {
          final timestamp = DateTime.tryParse(
            entry['timestamp'] as String? ?? '',
          );
          return timestamp != null && !timestamp.isBefore(reportCutoff);
        })
        .toList();

    await _write(preferences, _historyKey, history);
    await _write(preferences, _alertHistoryKey, alerts);
    await _write(preferences, _reportHistoryKey, reports);
  }

  Future<void> mergeReports(Iterable<WeatherReport> incoming) async {
    final preferences = await SharedPreferences.getInstance();
    final reports = _decodeList(preferences.getString(_reportHistoryKey))
        .map(WeatherReport.fromJson)
        .whereType<WeatherReport>()
        .fold<Map<String, WeatherReport>>(
          <String, WeatherReport>{},
          (map, report) => map..[report.id] = report,
        );
    for (final report in incoming) {
      reports[report.id] = report;
    }
    final values = reports.values.toList()
      ..sort((left, right) => left.timestamp.compareTo(right.timestamp));
    if (values.length > _maxReportHistoryEntries) {
      values.removeRange(0, values.length - _maxReportHistoryEntries);
    }
    await _write(
      preferences,
      _reportHistoryKey,
      values.map((report) => report.toJson()).toList(),
    );
  }

  Future<String> exportHistoryCsv({DateTime? from, DateTime? to}) async {
    final history = await loadHistory(from: from, to: to);
    final buffer = StringBuffer()
      ..writeln(
        'timestamp,source,location,latitude,longitude,temperature_c,'
        'humidity_pct,pressure_hpa,wind_speed_kmh,gust_kmh,wind_direction_deg,'
        'rain_rate_mm_h,dew_point_c,cape,upper_wind_speed_kmh,'
        'upper_wind_direction_deg,vertical_shear,pressure_trend_3h,'
        'severe_storm_risk,rotation_potential,alert_level,has_physical_inputs',
      );
    for (final entry in history) {
      buffer.writeln(
        [
          entry.timestamp.toIso8601String(),
          _csv(entry.source),
          _csv(entry.location),
          entry.latitude,
          entry.longitude,
          entry.temperature,
          entry.humidity,
          entry.pressure,
          entry.windSpeed,
          entry.gustSpeed,
          entry.windDirection,
          entry.rainRate,
          entry.dewPoint,
          entry.cape,
          entry.upperWindSpeed,
          entry.upperWindDirection,
          entry.verticalShear,
          entry.pressureTrend3h,
          entry.severeStormRisk,
          entry.rotationPotential,
          entry.alertLevel,
          entry.hasPhysicalInputs,
        ].join(','),
      );
    }
    return buffer.toString();
  }

  Future<void> save(Map<String, dynamic> state) async {
    final preferences = await SharedPreferences.getInstance();
    await _write(preferences, _storageKey, state);
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_storageKey);
    await preferences.remove(_historyKey);
    await preferences.remove(_alertHistoryKey);
    await preferences.remove(_reportHistoryKey);
  }

  Map<String, dynamic>? _decodeMap(String? encoded) {
    if (encoded == null) return null;
    try {
      final decoded = jsonDecode(encoded);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (error, stackTrace) {
      debugPrint('⚠️ Falha ao restaurar estado meteorológico: $error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  List<Map<String, dynamic>> _decodeList(String? encoded) {
    if (encoded == null) return [];
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! List) return [];
      return decoded.whereType<Map>().map(Map<String, dynamic>.from).toList();
    } catch (error, stackTrace) {
      debugPrint('⚠️ Falha ao restaurar histórico meteorológico: $error');
      debugPrintStack(stackTrace: stackTrace);
      return [];
    }
  }

  Future<void> _write(
    SharedPreferences preferences,
    String key,
    Object value,
  ) async {
    final saved = await preferences.setString(key, jsonEncode(value));
    if (!saved) {
      throw StateError('O armazenamento local recusou os dados');
    }
  }

  String _csv(Object? value) {
    final text = value?.toString() ?? '';
    return '"${text.replaceAll('"', '""')}"';
  }
}
