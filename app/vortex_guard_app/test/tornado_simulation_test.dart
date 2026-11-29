import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/tornado_simulation.dart';

void main() {
  test('supercell scenario reaches a formation window', () {
    final scenario = TornadoScenario.presets[1];
    final step = TornadoSimulation.evaluate(scenario, 85);

    expect(step.stage, 'JANELA DE FORMAÇÃO');
    expect(step.formationWindow, isTrue);
    expect(step.observationLevel, contains('SEM CONFIRMAÇÃO'));
  });

  test('stable scenario does not create a tornado formation window', () {
    final scenario = TornadoScenario.presets.first;
    final step = TornadoSimulation.evaluate(scenario, 85);

    expect(step.formationWindow, isFalse);
    expect(step.stage, isNot('JANELA DE FORMAÇÃO'));
  });

  test('exposes separate environmental, organization and rotation signals', () {
    final step = TornadoSimulation.evaluate(TornadoScenario.presets[1], 85);

    expect(step.environmentScore, greaterThan(0));
    expect(step.organizationScore, greaterThan(0));
    expect(step.lowLevelRotationScore, greaterThan(0));
    expect(step.uncertainty, inInclusiveRange(12, 78));
    expect(step.windowStartMinute, isNotNull);
    expect(step.windowEndMinute, greaterThan(step.windowStartMinute!));
  });

  test(
    'squall line keeps low-level rotation below the experimental window',
    () {
      final step = TornadoSimulation.evaluate(TornadoScenario.presets[2], 85);

      expect(step.organizationScore, greaterThan(step.lowLevelRotationScore));
      expect(step.formationWindow, isFalse);
      expect(step.windowStartMinute, isNull);
    },
  );
}
