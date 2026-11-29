import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/tornado_evidence.dart';

void main() {
  test('doppler or debris evidence raises confirmation analysis level', () {
    final result = TornadoEvidenceService.assess(
      const TornadoEvidenceInput(
        dopplerRotation: 80,
        debrisSignature: 75,
        sensorAgreement: 85,
      ),
    );

    expect(result.level, contains('PROVÁVEL'));
    expect(result.summary, contains('confirmação'));
  });

  test('weak independent sources do not confirm tornado', () {
    final result = TornadoEvidenceService.assess(
      const TornadoEvidenceInput(
        satelliteSeverity: 20,
        lightningActivity: 20,
        sensorAgreement: 20,
      ),
    );

    expect(result.level, isNot(contains('PROVÁVEL')));
    expect(result.level, anyOf('SEM CONFIRMAÇÃO', 'VIGILÂNCIA'));
  });
}
