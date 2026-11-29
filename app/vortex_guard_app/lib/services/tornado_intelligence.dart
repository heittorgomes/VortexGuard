class TornadoSignalSample {
  const TornadoSignalSample({
    required this.timestamp,
    required this.environmentalPotential,
    required this.severeStormRisk,
    required this.gustSpeed,
  });

  final DateTime timestamp;
  final double environmentalPotential;
  final double severeStormRisk;
  final double gustSpeed;
}

class TornadoAssessment {
  const TornadoAssessment({
    required this.state,
    required this.persistence,
    required this.signalConfidence,
    required this.summary,
    required this.hasDopplerEvidence,
  });

  final String state;
  final int persistence;
  final double signalConfidence;
  final String summary;
  final bool hasDopplerEvidence;

  bool get requiresShelter => state == 'AÇÃO IMEDIATA';
}

class TornadoIntelligence {
  const TornadoIntelligence._();

  static TornadoAssessment assess({
    required double environmentalPotential,
    required double severeStormRisk,
    required double gustSpeed,
    required bool hasPhysicalInputs,
    required String comparisonStatus,
    required bool officialTornadoAlert,
    required List<TornadoSignalSample> samples,
    double dopplerRotation = 0,
    double debrisSignature = 0,
  }) {
    final recent = samples
        .where(
          (sample) =>
              DateTime.now().difference(sample.timestamp).inMinutes <= 30,
        )
        .toList(growable: false);
    final persistence = recent
        .where((sample) => sample.environmentalPotential >= 50)
        .length;
    final sourceAgreement = comparisonStatus == 'CONCORDANTES' ? 12 : 0;
    final persistenceScore = (persistence * 8).clamp(0, 24);
    final confidence =
        (hasPhysicalInputs
                ? environmentalPotential * 0.55 +
                      severeStormRisk * 0.25 +
                      persistenceScore +
                      sourceAgreement
                : 0.0)
            .clamp(0, 99)
            .toDouble();

    if (dopplerRotation >= 75 || debrisSignature >= 70) {
      return TornadoAssessment(
        state: 'CONFIRMAÇÃO EM ANÁLISE',
        persistence: persistence,
        signalConfidence: confidence,
        summary:
            'Há assinatura Doppler ou de detritos compatível; aguarde '
            'confirmação oficial ou observação treinada.',
        hasDopplerEvidence: dopplerRotation >= 75,
      );
    }
    if (officialTornadoAlert) {
      return TornadoAssessment(
        state: 'ALERTA OFICIAL',
        persistence: persistence,
        signalConfidence: confidence,
        summary:
            'Há menção oficial a tornado. Siga imediatamente as autoridades.',
        hasDopplerEvidence: false,
      );
    }
    if (!hasPhysicalInputs) {
      return TornadoAssessment(
        state: 'DADOS INSUFICIENTES',
        persistence: persistence,
        signalConfidence: 0,
        summary: 'Sem perfil de vento em altitude para avaliar persistência.',
        hasDopplerEvidence: false,
      );
    }
    if (environmentalPotential >= 75 &&
        severeStormRisk >= 60 &&
        persistence >= 3 &&
        gustSpeed >= 90) {
      return TornadoAssessment(
        state: 'AÇÃO IMEDIATA',
        persistence: persistence,
        signalConfidence: confidence,
        summary:
            'Sinais ambientais persistentes e severos. Procure abrigo; '
            'isso não confirma rotação.',
        hasDopplerEvidence: false,
      );
    }
    if (environmentalPotential >= 50 && persistence >= 2) {
      return TornadoAssessment(
        state: 'VIGILÂNCIA REFORÇADA',
        persistence: persistence,
        signalConfidence: confidence,
        summary: 'Ambiente favorável com persistência. Acompanhe radar e alertas oficiais.',
        hasDopplerEvidence: false,
      );
    }
    return TornadoAssessment(
      state: environmentalPotential >= 25 ? 'MONITORAR' : 'BAIXO SINAL',
      persistence: persistence,
      signalConfidence: confidence,
      summary: 'O índice descreve o ambiente, não a existência de um tornado.',
      hasDopplerEvidence: false,
    );
  }
}
