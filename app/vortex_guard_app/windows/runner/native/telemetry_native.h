#ifndef TELEMETRY_NATIVE_H_
#define TELEMETRY_NATIVE_H_

#ifdef __cplusplus
extern "C" {
#endif

#ifdef _WIN32
#define TELEMETRY_NATIVE_API __declspec(dllexport)
#else
#define TELEMETRY_NATIVE_API
#endif

TELEMETRY_NATIVE_API double vortexguard_compute_severe_storm_risk(
    double pressure_trend_3h,
    double temperature,
    double dew_point,
    double vertical_shear,
    double cape,
    double humidity,
    double wind_direction,
    double upper_wind_direction,
    double rain_rate);

TELEMETRY_NATIVE_API double vortexguard_compute_evidence_score(
    double doppler_rotation,
    double debris_signature,
    double satellite_severity,
    double lightning_activity,
    double sensor_agreement,
    double community_confirmation);

#ifdef __cplusplus
}
#endif

#endif  // TELEMETRY_NATIVE_H_
