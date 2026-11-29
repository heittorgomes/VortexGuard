import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vortex_guard_app/services/notification_service.dart';

void main() {
  test('quiet hours support intervals that cross midnight', () {
    const preferences = NotificationPreferences(
      quietStartHour: 22,
      quietEndHour: 7,
    );

    expect(preferences.isQuiet(DateTime(2026, 10, 15, 23)), isTrue);
    expect(preferences.isQuiet(DateTime(2026, 10, 16, 6)), isTrue);
    expect(preferences.isQuiet(DateTime(2026, 10, 16, 12)), isFalse);
  });

  test('notification preferences persist their six user controls', () async {
    SharedPreferences.setMockInitialValues({});
    const expected = NotificationPreferences(
      officialAlerts: false,
      severeRisk: true,
      atmosphericAnomalies: false,
      tornadoAssessments: true,
      minimumAlertLevel: 3,
      quietStartHour: 21,
      quietEndHour: 6,
    );

    await NotificationService.savePreferences(expected);
    final actual = await NotificationService.loadPreferences();

    expect(actual.officialAlerts, expected.officialAlerts);
    expect(actual.severeRisk, expected.severeRisk);
    expect(actual.atmosphericAnomalies, expected.atmosphericAnomalies);
    expect(actual.tornadoAssessments, expected.tornadoAssessments);
    expect(actual.minimumAlertLevel, expected.minimumAlertLevel);
    expect(actual.quietStartHour, expected.quietStartHour);
    expect(actual.quietEndHour, expected.quietEndHour);
  });
}
