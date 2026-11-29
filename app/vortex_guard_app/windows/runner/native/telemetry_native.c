#include "telemetry_native.h"

#include <math.h>

static double ClampRiskScore(double score) {
  if (score < 0.0) {
    return 0.0;
  }
  if (score > 100.0) {
    return 100.0;
  }
  return score;
}

static double DirectionDifference(double first, double second) {
  double difference = fmod(fabs(first - second), 360.0);
  return difference > 180.0 ? 360.0 - difference : difference;
}

double vortexguard_compute_severe_storm_risk(double pressure_trend_3h,
                                             double temperature,
                                             double dew_point,
                                             double vertical_shear,
                                             double cape,
                                             double humidity,
                                             double wind_direction,
                                             double upper_wind_direction,
                                             double rain_rate) {
  double score = 0.0;

  if (pressure_trend_3h <= -6.0) {
    score += 30.0;
  } else if (pressure_trend_3h <= -3.0) {
    score += 20.0;
  } else if (pressure_trend_3h <= -1.5) {
    score += 10.0;
  }

  const double spread = temperature - dew_point;
  if (spread < 1.5) {
    score += 20.0;
  } else if (spread < 3.0) {
    score += 12.0;
  } else if (spread < 5.0) {
    score += 6.0;
  }

  if (vertical_shear > 25.0) {
    score += 25.0;
  } else if (vertical_shear > 18.0) {
    score += 18.0;
  } else if (vertical_shear > 12.0) {
    score += 8.0;
  }

  if (cape >= 2500.0) {
    score += 20.0;
  } else if (cape >= 1500.0) {
    score += 14.0;
  } else if (cape >= 800.0) {
    score += 8.0;
  } else if (humidity > 70.0) {
    score += 4.0;
  }

  const double direction_change =
      DirectionDifference(wind_direction, upper_wind_direction);
  if (direction_change > 45.0) {
    score += 15.0;
  } else if (direction_change > 25.0) {
    score += 8.0;
  }

  if (rain_rate > 30.0) {
    score += 10.0;
  } else if (rain_rate > 10.0) {
    score += 5.0;
  }

  return ClampRiskScore(score);
}

double vortexguard_compute_evidence_score(double doppler_rotation,
                                          double debris_signature,
                                          double satellite_severity,
                                          double lightning_activity,
                                          double sensor_agreement,
                                          double community_confirmation) {
  const double score =
      doppler_rotation * 0.30 +
      debris_signature * 0.30 +
      satellite_severity * 0.12 +
      lightning_activity * 0.10 +
      sensor_agreement * 0.10 +
      community_confirmation * 0.08;
  return ClampRiskScore(score);
}
