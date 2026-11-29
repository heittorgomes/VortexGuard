import 'package:flutter/foundation.dart';

import 'telemetry_native_platform_stub.dart'
    if (dart.library.ffi) 'telemetry_native_platform_ffi.dart'
    as telemetry_native_platform;

class TelemetryNative {
  TelemetryNative._();

  static final TelemetryNative instance = TelemetryNative._();

  bool get isLoaded =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  double computeSevereStormRisk({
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
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      final nativeResult = telemetry_native_platform
          .computeSevereStormRiskNative(
            pressureTrend3h: pressureTrend3h,
            temperature: temperature,
            dewPoint: dewPoint,
            verticalShear: verticalShear,
            cape: cape,
            humidity: humidity,
            windDirection: windDirection,
            upperWindDirection: upperWindDirection,
            rainRate: rainRate,
          );
      if (nativeResult >= 0) return nativeResult;
    }

    var score = 0.0;
    if (pressureTrend3h <= -6) {
      score += 30;
    } else if (pressureTrend3h <= -3) {
      score += 20;
    } else if (pressureTrend3h <= -1.5) {
      score += 10;
    }
    final spread = temperature - dewPoint;
    if (spread < 1.5) {
      score += 20;
    } else if (spread < 3) {
      score += 12;
    } else if (spread < 5) {
      score += 6;
    }
    if (verticalShear > 25) {
      score += 25;
    } else if (verticalShear > 18) {
      score += 18;
    } else if (verticalShear > 12) {
      score += 8;
    }
    if (cape >= 2500) {
      score += 20;
    } else if (cape >= 1500) {
      score += 14;
    } else if (cape >= 800) {
      score += 8;
    } else if (humidity > 70) {
      score += 4;
    }
    final difference = (windDirection - upperWindDirection).abs() % 360;
    final directionChange = difference > 180 ? 360 - difference : difference;
    if (directionChange > 45) {
      score += 15;
    } else if (directionChange > 25) {
      score += 8;
    }
    if (rainRate > 30) {
      score += 10;
    } else if (rainRate > 10) {
      score += 5;
    }
    return score.clamp(0, 100);
  }

  double computeEvidenceScore({
    required double dopplerRotation,
    required double debrisSignature,
    required double satelliteSeverity,
    required double lightningActivity,
    required double sensorAgreement,
    required double communityConfirmation,
  }) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      final nativeResult = telemetry_native_platform.computeEvidenceScoreNative(
        dopplerRotation: dopplerRotation,
        debrisSignature: debrisSignature,
        satelliteSeverity: satelliteSeverity,
        lightningActivity: lightningActivity,
        sensorAgreement: sensorAgreement,
        communityConfirmation: communityConfirmation,
      );
      if (nativeResult >= 0) return nativeResult;
    }
    return (dopplerRotation * 0.30 +
            debrisSignature * 0.30 +
            satelliteSeverity * 0.12 +
            lightningActivity * 0.10 +
            sensorAgreement * 0.10 +
            communityConfirmation * 0.08)
        .clamp(0, 100)
        .toDouble();
  }
}
