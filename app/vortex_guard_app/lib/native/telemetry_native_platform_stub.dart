double computeSevereStormRiskNative({
  required double pressureTrend3h,
  required double temperature,
  required double dewPoint,
  required double verticalShear,
  required double cape,
  required double humidity,
  required double windDirection,
  required double upperWindDirection,
  required double rainRate,
}) => -1;

double computeEvidenceScoreNative({
  required double dopplerRotation,
  required double debrisSignature,
  required double satelliteSeverity,
  required double lightningActivity,
  required double sensorAgreement,
  required double communityConfirmation,
}) => -1;
