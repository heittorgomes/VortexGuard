import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/tornado_intelligence.dart';

void main() {
  test('requires persistence before escalating to immediate action', () {
    final now = DateTime.now();
    final samples = List.generate(
      3,
      (index) => TornadoSignalSample(
        timestamp: now.subtract(Duration(minutes: index * 5)),
        environmentalPotential: 80,
        severeStormRisk: 75,
        gustSpeed: 110,
      ),
    );

    final assessment = TornadoIntelligence.assess(
      environmentalPotential: 80,
      severeStormRisk: 75,
      gustSpeed: 110,
      hasPhysicalInputs: true,
      comparisonStatus: 'CONCORDANTES',
      officialTornadoAlert: false,
      samples: samples,
    );

    expect(assessment.state, 'AÇÃO IMEDIATA');
    expect(assessment.persistence, 3);
    expect(assessment.hasDopplerEvidence, isFalse);
  });

  test('does not call an environmental signal a confirmed tornado', () {
    final assessment = TornadoIntelligence.assess(
      environmentalPotential: 65,
      severeStormRisk: 60,
      gustSpeed: 100,
      hasPhysicalInputs: true,
      comparisonStatus: 'CONCORDANTES',
      officialTornadoAlert: false,
      samples: [
        TornadoSignalSample(
          timestamp: DateTime.now(),
          environmentalPotential: 65,
          severeStormRisk: 60,
          gustSpeed: 100,
        ),
      ],
    );

    expect(assessment.state, isNot('ALERTA OFICIAL'));
    expect(assessment.summary, contains('ambiente'));
    expect(assessment.hasDopplerEvidence, isFalse);
  });
}
