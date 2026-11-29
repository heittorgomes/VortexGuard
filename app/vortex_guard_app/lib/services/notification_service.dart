import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'tornado_intelligence.dart';

class NotificationPreferences {
  const NotificationPreferences({
    this.officialAlerts = true,
    this.severeRisk = true,
    this.atmosphericAnomalies = true,
    this.tornadoAssessments = true,
    this.minimumAlertLevel = 2,
    this.quietStartHour = 0,
    this.quietEndHour = 0,
  });

  final bool officialAlerts;
  final bool severeRisk;
  final bool atmosphericAnomalies;
  final bool tornadoAssessments;
  final int minimumAlertLevel;
  final int quietStartHour;
  final int quietEndHour;

  bool get quietHoursEnabled => quietStartHour != quietEndHour;

  bool isQuiet(DateTime now) {
    if (!quietHoursEnabled) return false;
    final hour = now.hour;
    if (quietStartHour < quietEndHour) {
      return hour >= quietStartHour && hour < quietEndHour;
    }
    return hour >= quietStartHour || hour < quietEndHour;
  }

  NotificationPreferences copyWith({
    bool? officialAlerts,
    bool? severeRisk,
    bool? atmosphericAnomalies,
    bool? tornadoAssessments,
    int? minimumAlertLevel,
    int? quietStartHour,
    int? quietEndHour,
  }) {
    return NotificationPreferences(
      officialAlerts: officialAlerts ?? this.officialAlerts,
      severeRisk: severeRisk ?? this.severeRisk,
      atmosphericAnomalies: atmosphericAnomalies ?? this.atmosphericAnomalies,
      tornadoAssessments: tornadoAssessments ?? this.tornadoAssessments,
      minimumAlertLevel: minimumAlertLevel ?? this.minimumAlertLevel,
      quietStartHour: quietStartHour ?? this.quietStartHour,
      quietEndHour: quietEndHour ?? this.quietEndHour,
    );
  }
}

class NotificationService {
  NotificationService._();

  static final ValueNotifier<String?> actionNotifier = ValueNotifier(null);
  static const _lastRiskStateKey = 'vortexguard.notifications.last_risk.v2';
  static const _lastAnomalyStateKey =
      'vortexguard.notifications.last_anomaly.v2';
  static const _lastTornadoStateKey =
      'vortexguard.notifications.last_tornado.v2';
  static const _officialAlertStateKey =
      'vortexguard.notifications.official_state.v1';
  static const _pendingActionKey =
      'vortexguard.notifications.pending_action.v1';
  static const _mutedUntilKey = 'vortexguard.notifications.muted_until.v1';
  static const _startupRegistryKey =
      r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';
  static const _startupValueName = 'VortexGuardBackgroundMonitor';
  static const _preferencePrefix = 'vortexguard.notifications.preference.';
  static bool _initialized = false;
  static bool _backgroundMonitorStarted = false;
  static DateTime? _lastBackgroundMonitorCheck;

  static bool get isAvailable => _initialized && !kIsWeb && Platform.isWindows;

  static bool get isBackgroundMonitorStarted => _backgroundMonitorStarted;

  static DateTime? get lastBackgroundMonitorCheck =>
      _lastBackgroundMonitorCheck;

  static Future<NotificationPreferences> loadPreferences() async {
    final preferences = await SharedPreferences.getInstance();
    return NotificationPreferences(
      officialAlerts:
          preferences.getBool('${_preferencePrefix}official') ?? true,
      severeRisk: preferences.getBool('${_preferencePrefix}severe') ?? true,
      atmosphericAnomalies:
          preferences.getBool('${_preferencePrefix}anomaly') ?? true,
      tornadoAssessments:
          preferences.getBool('${_preferencePrefix}tornado') ?? true,
      minimumAlertLevel:
          preferences.getInt('${_preferencePrefix}minimum_level') ?? 2,
      quietStartHour:
          preferences.getInt('${_preferencePrefix}quiet_start') ?? 0,
      quietEndHour: preferences.getInt('${_preferencePrefix}quiet_end') ?? 0,
    );
  }

  static Future<void> savePreferences(NotificationPreferences value) async {
    final preferences = await SharedPreferences.getInstance();
    await Future.wait([
      preferences.setBool('${_preferencePrefix}official', value.officialAlerts),
      preferences.setBool('${_preferencePrefix}severe', value.severeRisk),
      preferences.setBool(
        '${_preferencePrefix}anomaly',
        value.atmosphericAnomalies,
      ),
      preferences.setBool(
        '${_preferencePrefix}tornado',
        value.tornadoAssessments,
      ),
      preferences.setInt(
        '${_preferencePrefix}minimum_level',
        value.minimumAlertLevel,
      ),
      preferences.setInt(
        '${_preferencePrefix}quiet_start',
        value.quietStartHour,
      ),
      preferences.setInt('${_preferencePrefix}quiet_end', value.quietEndHour),
    ]);
  }

  static Future<void> muteFor(Duration duration) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _mutedUntilKey,
      DateTime.now().add(duration).toIso8601String(),
    );
  }

  static Future<void> unmute() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_mutedUntilKey);
  }

  static String? takeAction() {
    final action = actionNotifier.value;
    actionNotifier.value = null;
    if (action != null) {
      unawaited(
        SharedPreferences.getInstance().then(
          (preferences) => preferences.remove(_pendingActionKey),
        ),
      );
    }
    return action;
  }

  static Future<String?> consumePendingAction() async {
    final current = takeAction();
    if (current != null) return current;
    final preferences = await SharedPreferences.getInstance();
    final action = preferences.getString(_pendingActionKey);
    if (action != null) await preferences.remove(_pendingActionKey);
    return action;
  }

  static Future<void> publishAction(String action) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_pendingActionKey, action);
    actionNotifier.value = action;
  }

  static Future<bool> isStartWithWindowsEnabled() async {
    if (!Platform.isWindows) return false;
    final result = await Process.run('reg.exe', [
      'query',
      _startupRegistryKey,
      '/v',
      _startupValueName,
    ]);
    return result.exitCode == 0;
  }

  static Future<void> setStartWithWindows({
    required bool enabled,
    double latitude = -23.55,
    double longitude = -46.63,
  }) async {
    if (!Platform.isWindows) {
      throw StateError('Inicialização automática disponível apenas no Windows');
    }
    if (!enabled) {
      final result = await Process.run('reg.exe', [
        'delete',
        _startupRegistryKey,
        '/v',
        _startupValueName,
        '/f',
      ]);
      if (result.exitCode != 0 && result.exitCode != 1) {
        throw StateError('Falha ao desativar inicialização: ${result.stderr}');
      }
      return;
    }
    final executable = _monitorExecutable();
    if (!await executable.exists()) {
      throw StateError('Monitor nativo não encontrado: ${executable.path}');
    }
    final command =
        '"${executable.path}" ${latitude.toString()} ${longitude.toString()}';
    final result = await Process.run('reg.exe', [
      'add',
      _startupRegistryKey,
      '/v',
      _startupValueName,
      '/t',
      'REG_SZ',
      '/d',
      command,
      '/f',
    ]);
    if (result.exitCode != 0) {
      throw StateError('Falha ao ativar inicialização: ${result.stderr}');
    }
  }

  static Future<void> startBackgroundMonitor({
    double latitude = -23.55,
    double longitude = -46.63,
  }) async {
    if (!Platform.isWindows) return;
    if (await checkBackgroundMonitor()) return;
    final executable = _monitorExecutable();
    if (!await executable.exists()) {
      throw StateError('Monitor nativo não encontrado: ${executable.path}');
    }
    try {
      await Process.start(executable.path, [
        latitude.toString(),
        longitude.toString(),
      ], mode: ProcessStartMode.detached);
    } on ProcessException catch (error) {
      throw StateError('Falha ao iniciar monitor nativo: $error');
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!await checkBackgroundMonitor()) {
      throw StateError('Monitor nativo não confirmou inicialização.');
    }
  }

  static Future<bool> checkBackgroundMonitor() async {
    if (!Platform.isWindows) return false;
    final executable = _monitorExecutable();
    if (!await executable.exists()) {
      _backgroundMonitorStarted = false;
      _lastBackgroundMonitorCheck = DateTime.now();
      return false;
    }
    final result = await Process.run(executable.path, ['--status']);
    _backgroundMonitorStarted = result.exitCode == 0;
    _lastBackgroundMonitorCheck = DateTime.now();
    return _backgroundMonitorStarted;
  }

  static Future<void> stopBackgroundMonitor() async {
    if (!Platform.isWindows) return;
    final executable = _monitorExecutable();
    if (!await executable.exists()) {
      throw StateError('Monitor nativo não encontrado: ${executable.path}');
    }
    final result = await Process.run(executable.path, ['--stop']);
    if (result.exitCode != 0) {
      throw StateError('Falha ao parar monitor nativo: ${result.stderr}');
    }
    _backgroundMonitorStarted = false;
    _lastBackgroundMonitorCheck = DateTime.now();
  }

  static Future<void> initialize() async {
    if (kIsWeb || !Platform.isWindows || _initialized) return;
    _initialized = true;
  }

  static Future<void> notifyRisk({
    required int alertLevel,
    required double severeStormRisk,
    required double rotationPotential,
    required String location,
    String source = 'modelo meteorológico',
    DateTime? dataTimestamp,
  }) async {
    if (!await _canNotify(category: 'severe', alertLevel: alertLevel)) {
      return;
    }
    final riskBand = severeStormRisk >= 75
        ? 'severe-75'
        : severeStormRisk >= 50
        ? 'severe-50'
        : 'alert-$alertLevel';
    final rotationBand = rotationPotential >= 75
        ? 'rotation-75'
        : rotationPotential >= 50
        ? 'rotation-50'
        : 'rotation-low';
    final state = '$location|$riskBand|$rotationBand';
    if (!await _shouldRealert(
      _lastRiskStateKey,
      state: state,
      severity: severeStormRisk,
      cooldown: const Duration(minutes: 30),
    )) {
      return;
    }
    final title = alertLevel >= 3
        ? 'VortexGuard: risco máximo'
        : 'VortexGuard: alerta meteorológico';
    final body =
        '$location • risco severo ${severeStormRisk.toStringAsFixed(0)}%'
        '${rotationPotential >= 50 ? ' • potencial ambiental de rotação elevado' : ''}';
    await _show(
      id: 1001,
      title: title,
      body: body,
      subtitle: '${_dataContext(source, dataTimestamp)} • não é confirmação',
      payload: 'severe',
    );
  }

  static Future<void> notifyOfficialAlert({
    required String description,
    required String severity,
    required String municipalities,
    required String validUntil,
    String source = 'INMET',
    DateTime? dataTimestamp,
  }) async {
    if (!await _canNotify(category: 'official', bypassQuietHours: true)) {
      return;
    }
    final fingerprint = '$description|$severity|$municipalities|$validUntil'
        .toLowerCase();
    if (!await _shouldRealert(
      _officialAlertStateKey,
      state: fingerprint,
      severity: 1,
      cooldown: const Duration(hours: 6),
    )) {
      return;
    }
    await _show(
      id: 2000 + (fingerprint.hashCode & 0x3ff),
      title: 'VortexGuard: alerta oficial do INMET',
      body: '$description • $severity',
      subtitle:
          'Municípios: ${_compact(municipalities, 180)} • válido até $validUntil • '
          '${_dataContext(source, dataTimestamp)}',
      payload: 'official',
    );
  }

  static Future<void> notifyAtmosphericAnomaly({
    required double anomalyScore,
    required String summary,
    required String location,
    String source = 'histórico local',
    DateTime? dataTimestamp,
  }) async {
    if (anomalyScore < 70 || !await _canNotify(category: 'anomaly')) {
      return;
    }
    final band = anomalyScore >= 85 ? 'extreme' : 'high';
    final state = '$location|$band';
    if (!await _shouldRealert(
      _lastAnomalyStateKey,
      state: state,
      severity: anomalyScore,
      cooldown: const Duration(hours: 2),
    )) {
      return;
    }
    await _show(
      id: 3001,
      title: 'VortexGuard: mudança atmosférica incomum',
      body: '$location • $summary',
      subtitle:
          '${_dataContext(source, dataTimestamp)} • não é confirmação de tornado',
      payload: 'anomaly',
    );
  }

  static Future<void> notifyTornadoAssessment({
    required TornadoAssessment assessment,
    required String location,
    String source = 'inteligência local',
    DateTime? dataTimestamp,
  }) async {
    final urgent = assessment.state == 'AÇÃO IMEDIATA';
    if ((assessment.state != 'AÇÃO IMEDIATA' &&
            assessment.state != 'ALERTA OFICIAL') ||
        !await _canNotify(
          category: 'tornado',
          bypassQuietHours: urgent || assessment.state == 'ALERTA OFICIAL',
        )) {
      return;
    }
    final state = '$location|${assessment.state}';
    if (!await _shouldRealert(
      _lastTornadoStateKey,
      state: state,
      severity: urgent ? 2 : 1,
      cooldown: const Duration(minutes: 20),
    )) {
      return;
    }
    await _show(
      id: 4001,
      title: assessment.state == 'ALERTA OFICIAL'
          ? 'VortexGuard: alerta oficial'
          : 'VortexGuard: procure abrigo',
      body: '$location • ${assessment.summary}',
      subtitle:
          '${_dataContext(source, dataTimestamp)} • '
          'sem confirmação Doppler automática',
      payload: 'tornado',
    );
  }

  static File _monitorExecutable() {
    return File(
      '${File(Platform.resolvedExecutable).parent.path}'
      '${Platform.pathSeparator}vortex_guard_background_monitor.exe',
    );
  }

  static Future<bool> _canNotify({
    required String category,
    int? alertLevel,
    bool bypassQuietHours = false,
  }) async {
    if (!isAvailable) return false;
    final preferences = await loadPreferences();
    final enabled = switch (category) {
      'official' => preferences.officialAlerts,
      'severe' => preferences.severeRisk,
      'anomaly' => preferences.atmosphericAnomalies,
      'tornado' => preferences.tornadoAssessments,
      _ => false,
    };
    if (!enabled ||
        alertLevel != null && alertLevel < preferences.minimumAlertLevel) {
      return false;
    }
    final stored = await SharedPreferences.getInstance();
    final mutedUntil = DateTime.tryParse(
      stored.getString(_mutedUntilKey) ?? '',
    );
    if (mutedUntil != null && mutedUntil.isAfter(DateTime.now())) {
      return false;
    }
    if (!bypassQuietHours && preferences.isQuiet(DateTime.now())) {
      return false;
    }
    return true;
  }

  static Future<bool> _shouldRealert(
    String key, {
    required String state,
    required double severity,
    required Duration cooldown,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(key);
    if (raw != null) {
      dynamic stored;
      try {
        stored = jsonDecode(raw);
      } on FormatException {
        debugPrint('Estado de notificação inválido removido: $key');
        await preferences.remove(key);
        stored = null;
      }
      if (stored is Map<String, dynamic> && stored['state'] == state) {
        final notifiedAtValue = stored['notifiedAt'];
        final severityValue = stored['severity'];
        final notifiedAt = notifiedAtValue is String
            ? DateTime.tryParse(notifiedAtValue)
            : null;
        final previousSeverity = severityValue is num
            ? severityValue.toDouble()
            : 0;
        if (notifiedAt != null &&
            DateTime.now().difference(notifiedAt) < cooldown &&
            severity <= previousSeverity) {
          return false;
        }
      }
    }
    await preferences.setString(
      key,
      jsonEncode({
        'state': state,
        'severity': severity,
        'notifiedAt': DateTime.now().toIso8601String(),
      }),
    );
    return true;
  }

  static String _dataContext(String source, DateTime? timestamp) {
    if (timestamp == null) return 'Fonte: $source';
    final age = DateTime.now().difference(timestamp);
    final minutes = age.inMinutes.clamp(0, 9999);
    return 'Fonte: $source • dados há $minutes min';
  }

  static Future<void> _show({
    required int id,
    required String title,
    required String body,
    required String subtitle,
    required String payload,
  }) async {
    if (!Platform.isWindows) {
      return;
    }
    final executable = _monitorExecutable();
    if (!executable.existsSync()) {
      debugPrint('Monitor nativo não encontrado: ${executable.path}');
      return;
    }
    try {
      final result = await Process.run(executable.path, [
        '--notify',
        _compact(title, 120),
        _compact('$body • $subtitle', 900),
        payload == 'tornado' ? 'open_emergency' : 'open_radar',
      ]);
      if (result.exitCode != 0) {
        debugPrint('Falha ao exibir notificação nativa: ${result.stderr}');
      }
    } on ProcessException catch (error) {
      debugPrint('Não foi possível iniciar a notificação nativa: $error');
    } catch (error) {
      debugPrint('Erro inesperado ao exibir notificação nativa: $error');
    }
  }

  static String _compact(String value, int maxCharacters) {
    final normalized = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length <= maxCharacters) return normalized;
    return '${normalized.substring(0, maxCharacters - 1)}…';
  }
}
