enum MonitoringQualityLevel { good, caution, unavailable }

class MonitoringQuality {
  const MonitoringQuality({
    required this.score,
    required this.level,
    required this.label,
    required this.detail,
  });

  final int score;
  final MonitoringQualityLevel level;
  final String label;
  final String detail;

  static MonitoringQuality evaluate({
    required DateTime? dataTimestamp,
    required bool isFallback,
    required bool hasPhysicalInputs,
    required String comparisonStatus,
    required bool officialAlertsUnavailable,
  }) {
    if (dataTimestamp == null) {
      return const MonitoringQuality(
        score: 0,
        level: MonitoringQualityLevel.unavailable,
        label: 'SEM LEITURA',
        detail: 'Nenhuma observação meteorológica confirmada está disponível.',
      );
    }

    var score = 100;
    final age = DateTime.now().difference(dataTimestamp);
    if (age > const Duration(minutes: 30)) {
      score -= 45;
    } else if (age > const Duration(minutes: 10)) {
      score -= 25;
    } else if (age > const Duration(minutes: 5)) {
      score -= 10;
    }
    if (isFallback) score -= 20;
    if (!hasPhysicalInputs) score -= 15;
    if (comparisonStatus == 'DIVERGENTES') score -= 15;
    if (comparisonStatus == 'SEM COMPARAÇÃO') score -= 5;
    if (officialAlertsUnavailable) score -= 5;
    score = score.clamp(0, 100);

    final level = score >= 75
        ? MonitoringQualityLevel.good
        : score >= 40
        ? MonitoringQualityLevel.caution
        : MonitoringQualityLevel.unavailable;
    final label = switch (level) {
      MonitoringQualityLevel.good => 'BOA',
      MonitoringQualityLevel.caution => 'ATENÇÃO',
      MonitoringQualityLevel.unavailable => 'LIMITADA',
    };
    return MonitoringQuality(
      score: score,
      level: level,
      label: label,
      detail: _detail(
        age: age,
        isFallback: isFallback,
        hasPhysicalInputs: hasPhysicalInputs,
        comparisonStatus: comparisonStatus,
      ),
    );
  }

  static String _detail({
    required Duration age,
    required bool isFallback,
    required bool hasPhysicalInputs,
    required String comparisonStatus,
  }) {
    final factors = <String>[];
    if (age > const Duration(minutes: 10)) {
      factors.add('leitura com ${age.inMinutes} min');
    }
    if (isFallback) factors.add('fonte alternativa');
    if (!hasPhysicalInputs) factors.add('sem vento em altitude');
    if (comparisonStatus == 'DIVERGENTES') {
      factors.add('fontes divergentes');
    }
    if (factors.isEmpty) {
      return 'Leitura recente com suporte físico disponível.';
    }
    return factors.join(' • ');
  }
}
