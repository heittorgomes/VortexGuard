import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vortex_guard_app/services/weather_persistence.dart';

void main() {
  WeatherHistoryEntry entry(DateTime timestamp, {double risk = 20}) {
    return WeatherHistoryEntry(
      timestamp: timestamp,
      source: 'Teste',
      location: 'São Paulo',
      latitude: -23.55,
      longitude: -46.63,
      temperature: 24,
      humidity: 70,
      pressure: 1013,
      windSpeed: 20,
      gustSpeed: 30,
      windDirection: 180,
      rainRate: 0,
      dewPoint: 18,
      cape: 800,
      upperWindSpeed: 40,
      upperWindDirection: 220,
      verticalShear: 12,
      pressureTrend3h: 0,
      severeStormRisk: risk,
      rotationPotential: 5,
      alertLevel: 0,
      hasPhysicalInputs: true,
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('filters persisted readings by an inclusive period', () async {
    final persistence = WeatherPersistence();
    final first = DateTime(2026, 1, 1, 10);
    final second = DateTime(2026, 1, 1, 11);
    await persistence.appendHistory(entry(first));
    await persistence.appendHistory(entry(second, risk: 80));

    final result = await persistence.loadHistory(from: first, to: first);

    expect(result, hasLength(1));
    expect(result.single.timestamp, first);
  });

  test('exports CSV with escaped text and all readings', () async {
    final persistence = WeatherPersistence();
    await persistence.appendHistory(entry(DateTime(2026, 1, 1)));

    final csv = await persistence.exportHistoryCsv();

    expect(csv, startsWith('timestamp,source,location,'));
    expect(csv, contains('"Teste"'));
    expect(csv.split('\n'), hasLength(3));
  });

  test('persists and restores local weather reports', () async {
    final persistence = WeatherPersistence();
    final report = WeatherReport(
      id: 'report-1',
      timestamp: DateTime(2026, 1, 1, 12),
      location: 'São Paulo',
      latitude: -23.55,
      longitude: -46.63,
      type: 'Granizo',
      note: 'Pedras pequenas',
      source: 'Relato do usuário',
    );

    await persistence.appendReport(report);
    final reports = await persistence.loadReports();

    expect(reports, hasLength(1));
    expect(reports.single.id, 'report-1');
    expect(reports.single.type, 'Granizo');
    expect(reports.single.note, 'Pedras pequenas');
    expect(reports.single.latitude, -23.55);
  });

  test('clear removes local weather reports', () async {
    final persistence = WeatherPersistence();
    await persistence.appendReport(
      WeatherReport(
        id: 'report-1',
        timestamp: DateTime(2026, 1, 1),
        location: 'São Paulo',
        latitude: null,
        longitude: null,
        type: 'Alagamento',
        note: '',
        source: 'Relato do usuário',
      ),
    );

    await persistence.clear();

    expect(await persistence.loadReports(), isEmpty);
  });

  test('prune removes old local readings and reports', () async {
    final persistence = WeatherPersistence();
    final old = DateTime.now().subtract(const Duration(days: 10));
    final recent = DateTime.now().subtract(const Duration(days: 2));
    await persistence.appendHistory(entry(old));
    await persistence.appendHistory(entry(recent));
    await persistence.appendReport(
      WeatherReport(
        id: 'old-report',
        timestamp: old,
        location: 'São Paulo',
        latitude: null,
        longitude: null,
        type: 'Granizo',
        note: '',
        source: 'Relato local',
      ),
    );

    await persistence.pruneOlderThan(
      historyRetention: const Duration(days: 7),
      reportRetention: const Duration(days: 7),
    );

    expect(await persistence.loadHistory(), hasLength(1));
    expect(await persistence.loadReports(), isEmpty);
  });

  test('ignores malformed persisted JSON without failing startup', () async {
    SharedPreferences.setMockInitialValues({
      'vortexguard.weather_state.v1': 'invalid json',
      'vortexguard.weather_history.v1': 'invalid json',
      'vortexguard.alert_history.v1': 'invalid json',
      'vortexguard.report_history.v1': 'invalid json',
    });
    final persistence = WeatherPersistence();

    await persistence.pruneOlderThan();

    expect(await persistence.load(), isNull);
    expect(await persistence.loadHistory(), isEmpty);
    expect(await persistence.loadAlertHistory(), isEmpty);
    expect(await persistence.loadReports(), isEmpty);
  });
}
