import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'weather_persistence.dart';

class ReportSyncSettings {
  const ReportSyncSettings({required this.endpoint, required this.token});

  final String endpoint;
  final String token;

  bool get isConfigured => endpoint.trim().isNotEmpty;
}

class ReportSyncResult {
  const ReportSyncResult({
    required this.uploaded,
    required this.reports,
    required this.serverMessage,
  });

  final int uploaded;
  final List<WeatherReport> reports;
  final String serverMessage;

  int get downloaded => reports.length;
}

class ReportSyncService {
  ReportSyncService({http.Client? client}) : _client = client ?? http.Client();

  static const _endpointKey = 'vortexguard.report_sync.endpoint.v1';
  static const _tokenKey = 'vortexguard.report_sync.token.v1';
  static const _deviceKey = 'vortexguard.report_sync.device.v1';

  final http.Client _client;

  Future<ReportSyncSettings> loadSettings() async {
    final preferences = await SharedPreferences.getInstance();
    return ReportSyncSettings(
      endpoint: preferences.getString(_endpointKey) ?? '',
      token: preferences.getString(_tokenKey) ?? '',
    );
  }

  Future<void> saveSettings({
    required String endpoint,
    required String token,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final normalizedEndpoint = endpoint.trim().replaceFirst(RegExp(r'/$'), '');
    await preferences.setString(_endpointKey, normalizedEndpoint);
    await preferences.setString(_tokenKey, token.trim());
  }

  Future<ReportSyncResult> sync(List<WeatherReport> reports) async {
    final settings = await loadSettings();
    if (!settings.isConfigured) {
      throw StateError('Sincronização online não configurada');
    }

    final deviceId = await _deviceId();
    final uri = _syncUri(settings.endpoint);
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'X-VortexGuard-Device': deviceId,
    };
    if (settings.token.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${settings.token.trim()}';
    }

    final response = await _client
        .post(
          uri,
          headers: headers,
          body: jsonEncode({
            'device_id': deviceId,
            'reports': reports.map((report) => report.toJson()).toList(),
          }),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Servidor de relatos respondeu HTTP ${response.statusCode}',
      );
    }

    final payload = jsonDecode(response.body);
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Resposta de sincronização inválida');
    }
    final remoteReports =
        (payload['reports'] as List?)
            ?.map(
              (item) => item is Map<String, dynamic>
                  ? WeatherReport.fromJson(item)
                  : null,
            )
            .whereType<WeatherReport>()
            .toList(growable: false) ??
        const <WeatherReport>[];
    return ReportSyncResult(
      uploaded: (payload['uploaded'] as num?)?.toInt() ?? remoteReports.length,
      reports: remoteReports,
      serverMessage: payload['message'] as String? ?? 'Sincronização concluída',
    );
  }

  Uri _syncUri(String endpoint) {
    final base = Uri.tryParse(endpoint);
    if (base == null || !base.hasScheme || base.host.isEmpty) {
      throw const FormatException('Endpoint de sincronização inválido');
    }
    return base.path.endsWith('/v1/reports/sync')
        ? base
        : base.resolve('/v1/reports/sync');
  }

  Future<String> _deviceId() async {
    final preferences = await SharedPreferences.getInstance();
    final existing = preferences.getString(_deviceKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final random = Random();
    final id =
        'vg-${DateTime.now().microsecondsSinceEpoch}-'
        '${random.nextInt(1 << 32).toRadixString(16)}';
    await preferences.setString(_deviceKey, id);
    return id;
  }

  void dispose() => _client.close();
}
