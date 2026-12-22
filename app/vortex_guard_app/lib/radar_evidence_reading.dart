/// Snapshot of a location-specific API estimate, separate from radar frames.
/// It is not an observed rotating storm, probability or tornado confirmation.
class RadarEvidenceReading {
  const RadarEvidenceReading({
    required this.latitude,
    required this.longitude,
    required this.source,
    required this.receivedAt,
    required this.score,
  });

  static const maxAge = Duration(minutes: 10);
  final double latitude;
  final double longitude;
  final String source;
  final DateTime receivedAt;
  final double score;

  bool isCurrent(DateTime now) {
    final age = now.difference(receivedAt);
    return latitude.isFinite &&
        latitude.abs() <= 90 &&
        longitude.isFinite &&
        longitude.abs() <= 180 &&
        source.trim().isNotEmpty &&
        score.isFinite &&
        score >= 0 &&
        score <= 100 &&
        !age.isNegative &&
        age < maxAge;
  }

  bool shouldMark(DateTime now) => isCurrent(now) && score >= 25;
}
