enum TornadoScenarioType { stable, supercell, squallLine }

class TornadoScenario {
  const TornadoScenario({
    required this.type,
    required this.title,
    required this.description,
    required this.cape,
    required this.deepLayerShear,
    required this.srh01,
    required this.moisture,
    required this.lcl,
    required this.lift,
    required this.stormOrganization,
    required this.lightningTrend,
  });

  final TornadoScenarioType type;
  final String title;
  final String description;
  final double cape;
  final double deepLayerShear;
  final double srh01;
  final double moisture;
  final double lcl;
  final double lift;
  final double stormOrganization;
  final double lightningTrend;

  static const presets = <TornadoScenario>[
    TornadoScenario(
      type: TornadoScenarioType.stable,
      title: 'Ambiente estável',
      description:
          'Pouca energia e organização insuficiente para uma supercélula.',
      cape: 350,
      deepLayerShear: 8,
      srh01: 30,
      moisture: 62,
      lcl: 1800,
      lift: 22,
      stormOrganization: 18,
      lightningTrend: 10,
    ),
    TornadoScenario(
      type: TornadoScenarioType.supercell,
      title: 'Supercélula tornádica',
      description:
          'Cenário experimental com energia, umidade, cisalhamento e rotação '
          'de baixos níveis alinhados.',
      cape: 2400,
      deepLayerShear: 26,
      srh01: 220,
      moisture: 86,
      lcl: 750,
      lift: 78,
      stormOrganization: 84,
      lightningTrend: 80,
    ),
    TornadoScenario(
      type: TornadoScenarioType.squallLine,
      title: 'Linha de tempestade',
      description:
          'Vento severo e chuva intensa, mas com menor concentração de rotação '
          'de baixos níveis.',
      cape: 1700,
      deepLayerShear: 23,
      srh01: 75,
      moisture: 81,
      lcl: 1100,
      lift: 86,
      stormOrganization: 70,
      lightningTrend: 68,
    ),
  ];
}

class TornadoSimulationStep {
  const TornadoSimulationStep({
    required this.minute,
    required this.stage,
    required this.environmentalPotential,
    required this.environmentScore,
    required this.organizationScore,
    required this.lowLevelRotationScore,
    required this.uncertainty,
    required this.formationWindow,
    required this.windowStartMinute,
    required this.windowEndMinute,
    required this.observationLevel,
    required this.summary,
    required this.recommendation,
  });

  final int minute;
  final String stage;
  final double environmentalPotential;
  final double environmentScore;
  final double organizationScore;
  final double lowLevelRotationScore;
  final double uncertainty;
  final bool formationWindow;
  final int? windowStartMinute;
  final int? windowEndMinute;
  final String observationLevel;
  final String summary;
  final String recommendation;
}

class TornadoSimulation {
  const TornadoSimulation._();

  static TornadoSimulationStep evaluate(TornadoScenario scenario, int minute) {
    final normalizedMinute = minute.clamp(0, 120).toInt();
    final metrics = _metrics(scenario, normalizedMinute);
    final window = _isFormationWindow(metrics);
    final windowRange = formationWindow(scenario);
    final potential = _combinedPotential(metrics);

    if (normalizedMinute < 15) {
      return _step(
        normalizedMinute,
        'AMBIENTE',
        potential,
        metrics,
        window,
        windowRange,
        'Ingredientes atmosféricos sendo avaliados.',
        'Acompanhar dados; ainda não há tempestade organizada.',
      );
    }
    if (normalizedMinute < 40) {
      return _step(
        normalizedMinute,
        'INICIAÇÃO',
        potential,
        metrics,
        window,
        windowRange,
        'Convecção pode começar se houver gatilho suficiente.',
        'Observar crescimento vertical e atividade elétrica.',
      );
    }
    if (normalizedMinute < 70) {
      return _step(
        normalizedMinute,
        'ORGANIZAÇÃO',
        potential,
        metrics,
        window,
        windowRange,
        'A tempestade está ganhando estrutura e pode se organizar.',
        'Procurar persistência de rotação e deslocamento da célula.',
      );
    }
    if (window) {
      return _step(
        normalizedMinute,
        'JANELA DE FORMAÇÃO',
        potential,
        metrics,
        true,
        windowRange,
        'Ambiente, organização e rotação de baixos níveis estão alinhados '
            'neste cenário experimental.',
        'Abrigar-se se houver alerta oficial; isto não confirma tornado.',
      );
    }
    return _step(
      normalizedMinute,
      'TEMPESTADE SEVERA',
      potential,
      metrics,
      false,
      windowRange,
      'A tempestade pode produzir vento forte, chuva ou granizo.',
      'Monitorar radar, alertas oficiais e relatos confiáveis.',
    );
  }

  static ({int? start, int? end}) formationWindow(TornadoScenario scenario) {
    int? start;
    int? end;
    for (var minute = 0; minute <= 120; minute += 5) {
      final metrics = _metrics(scenario, minute);
      if (_isFormationWindow(metrics)) {
        start ??= minute;
        end = minute;
      }
    }
    return (start: start, end: end);
  }

  static ({double environment, double organization, double lowLevelRotation})
  _metrics(TornadoScenario scenario, int minute) {
    final cape = (scenario.cape / 2500 * 100).clamp(0.0, 100.0);
    final shear = (scenario.deepLayerShear / 30 * 100).clamp(0.0, 100.0);
    final helicity = (scenario.srh01 / 250 * 100).clamp(0.0, 100.0);
    final lowLcl = (100 - scenario.lcl / 2000 * 100).clamp(0.0, 100.0);
    final environment =
        (cape * 0.28 +
                shear * 0.24 +
                scenario.moisture * 0.20 +
                lowLcl * 0.14 +
                scenario.lift * 0.14)
            .clamp(0.0, 99.0)
            .toDouble();
    final growth = _growthCurve(minute);
    final weakening = _weakeningCurve(minute);
    final organization =
        (scenario.stormOrganization * growth +
            scenario.lightningTrend * 0.20 * growth) *
        weakening;
    final lowLevelRotation =
        (helicity * 0.50 +
            shear * 0.20 +
            scenario.moisture * 0.15 +
            lowLcl * 0.15) *
        growth *
        weakening;
    return (
      environment: environment,
      organization: organization.clamp(0.0, 99.0).toDouble(),
      lowLevelRotation: lowLevelRotation.clamp(0.0, 99.0).toDouble(),
    );
  }

  static bool _isFormationWindow(
    ({double environment, double organization, double lowLevelRotation})
    metrics,
  ) {
    return metrics.lowLevelRotation >= 58 &&
        metrics.organization >= 62 &&
        metrics.environment >= 58;
  }

  static double _combinedPotential(
    ({double environment, double organization, double lowLevelRotation})
    metrics,
  ) {
    return (metrics.environment * 0.40 +
            metrics.organization * 0.25 +
            metrics.lowLevelRotation * 0.35)
        .clamp(0.0, 99.0)
        .toDouble();
  }

  static double _growthCurve(int minute) {
    if (minute <= 10) return minute / 10 * 0.12;
    if (minute <= 45) return 0.12 + (minute - 10) / 35 * 0.58;
    if (minute <= 80) return 0.70 + (minute - 45) / 35 * 0.30;
    return 1;
  }

  static double _weakeningCurve(int minute) {
    if (minute <= 95) return 1;
    return (1 - (minute - 95) / 40).clamp(0.55, 1.0);
  }

  static TornadoSimulationStep _step(
    int minute,
    String stage,
    double potential,
    ({double environment, double organization, double lowLevelRotation})
    metrics,
    bool window,
    ({int? start, int? end}) windowRange,
    String summary,
    String recommendation,
  ) {
    final uncertainty =
        (100 -
                (metrics.environment +
                        metrics.organization +
                        metrics.lowLevelRotation) /
                    3)
            .clamp(12.0, 78.0)
            .toDouble();
    return TornadoSimulationStep(
      minute: minute,
      stage: stage,
      environmentalPotential: potential,
      environmentScore: metrics.environment,
      organizationScore: metrics.organization,
      lowLevelRotationScore: metrics.lowLevelRotation,
      uncertainty: uncertainty,
      formationWindow: window,
      windowStartMinute: windowRange.start,
      windowEndMinute: windowRange.end,
      observationLevel: window
          ? 'AMBIENTE FAVORÁVEL • SEM CONFIRMAÇÃO'
          : 'SEM EVIDÊNCIA TORNÁDICA',
      summary: summary,
      recommendation: recommendation,
    );
  }
}
