import 'dart:ffi';

typedef _ComputeSevereStormRiskNative = Double Function(
  Double pressureTrend3h,
  Double temperature,
  Double dewPoint,
  Double verticalShear,
  Double cape,
  Double humidity,
  Double windDirection,
  Double upperWindDirection,
  Double rainRate,
);

typedef _ComputeSevereStormRisk = double Function(
  double pressureTrend3h,
  double temperature,
  double dewPoint,
  double verticalShear,
  double cape,
  double humidity,
  double windDirection,
  double upperWindDirection,
  double rainRate,
);

typedef _ComputeEvidenceScoreNative = Double Function(
  Double dopplerRotation,
  Double debrisSignature,
  Double satelliteSeverity,
  Double lightningActivity,
  Double sensorAgreement,
  Double communityConfirmation,
);

typedef _ComputeEvidenceScore = double Function(
  double dopplerRotation,
  double debrisSignature,
  double satelliteSeverity,
  double lightningActivity,
  double sensorAgreement,
  double communityConfirmation,
);

_ComputeSevereStormRisk? _computeSevereStormRisk;
_ComputeEvidenceScore? _computeEvidenceScore;

void loadTelemetryNative() {
  if (_computeSevereStormRisk != null && _computeEvidenceScore != null) {
    return;
  }
  try {
    final library = DynamicLibrary.open('telemetry_native.dll');
    _computeSevereStormRisk ??= library
        .lookupFunction<_ComputeSevereStormRiskNative, _ComputeSevereStormRisk>(
          'vortexguard_compute_severe_storm_risk',
        );
    _computeEvidenceScore ??= library
        .lookupFunction<_ComputeEvidenceScoreNative, _ComputeEvidenceScore>(
          'vortexguard_compute_evidence_score',
        );
  } catch (_) {
    _computeSevereStormRisk = null;
    _computeEvidenceScore = null;
  }
}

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
}) {
  loadTelemetryNative();
  final compute = _computeSevereStormRisk;
  if (compute == null) return -1;
  return compute(
    pressureTrend3h,
    temperature,
    dewPoint,
    verticalShear,
    cape,
    humidity,
    windDirection,
    upperWindDirection,
    rainRate,
  );
}

double computeEvidenceScoreNative({
  required double dopplerRotation,
  required double debrisSignature,
  required double satelliteSeverity,
  required double lightningActivity,
  required double sensorAgreement,
  required double communityConfirmation,
}) {
  loadTelemetryNative();
  final compute = _computeEvidenceScore;
  if (compute == null) return -1;
  return compute(
    dopplerRotation,
    debrisSignature,
    satelliteSeverity,
    lightningActivity,
    sensorAgreement,
    communityConfirmation,
  );
}
