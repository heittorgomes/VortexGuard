import '../native/telemetry_native.dart';

class TornadoEvidenceInput {
  const TornadoEvidenceInput({
    this.dopplerRotation = 0,
    this.debrisSignature = 0,
    this.satelliteSeverity = 0,
    this.lightningActivity = 0,
    this.sensorAgreement = 0,
    this.communityConfirmation = 0,
  });

  final double dopplerRotation;
  final double debrisSignature;
  final double satelliteSeverity;
  final double lightningActivity;
  final double sensorAgreement;
  final double communityConfirmation;
}

class TornadoEvidenceAssessment {
  const TornadoEvidenceAssessment({
    required this.score,
    required this.level,
    required this.summary,
  });

  final double score;
  final String level;
  final String summary;
}

class TornadoEvidenceService {
  const TornadoEvidenceService._();

  static TornadoEvidenceAssessment assess(TornadoEvidenceInput evidence) {
    final doppler = evidence.dopplerRotation.clamp(0, 100).toDouble();
    final debris = evidence.debrisSignature.clamp(0, 100).toDouble();
    final satellite = evidence.satelliteSeverity.clamp(0, 100).toDouble();
    final lightning = evidence.lightningActivity.clamp(0, 100).toDouble();
    final sensors = evidence.sensorAgreement.clamp(0, 100).toDouble();
    final community = evidence.communityConfirmation.clamp(0, 100).toDouble();

    final score = TelemetryNative.instance.computeEvidenceScore(
      dopplerRotation: doppler,
      debrisSignature: debris,
      satelliteSeverity: satellite,
      lightningActivity: lightning,
      sensorAgreement: sensors,
      communityConfirmation: community,
    );

    if (doppler >= 75 || debris >= 70) {
      return TornadoEvidenceAssessment(
        score: score,
        level: 'PROVÁVEL • AGUARDAR CONFIRMAÇÃO OFICIAL',
        summary:
            'Rotação Doppler ou assinatura de detritos exige confirmação '
            'por órgão meteorológico ou observador treinado.',
      );
    }
    if (score >= 60) {
      return TornadoEvidenceAssessment(
        score: score,
        level: 'RISCO ELEVADO',
        summary:
            'Vários sinais são compatíveis com tempestade severa; '
            'não representa confirmação de tornado.',
      );
    }
    if (score >= 35) {
      return TornadoEvidenceAssessment(
        score: score,
        level: 'VIGILÂNCIA',
        summary: 'Existem sinais ambientais ou observacionais que precisam de persistência.',
      );
    }
    return const TornadoEvidenceAssessment(
      score: 0,
      level: 'SEM CONFIRMAÇÃO',
      summary: 'Os dados atuais não constituem evidência suficiente para reconhecer tornado.',
    );
  }
}
