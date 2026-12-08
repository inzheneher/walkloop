import 'package:latlong2/latlong.dart';

enum WalkMode {
  /// Start and finish at the same point (A -> A).
  loop,

  /// Start at A and finish at B with a detour matching the target distance/time.
  pointToPoint,
}

enum WalkGoalType {
  distance,
  duration,
}

class WalkRequest {
  const WalkRequest({
    required this.start,
    required this.mode,
    required this.goalType,
    this.end,
    this.targetDistanceMeters,
    this.targetDuration,
    this.walkingSpeedKmh = 5.0,
    this.variantCount = 3,
    this.seedOffset = 0,
  }) : assert(
          mode == WalkMode.loop || end != null,
          'end point is required when mode is WalkMode.pointToPoint',
        );

  final LatLng start;
  final LatLng? end;
  final WalkMode mode;
  final WalkGoalType goalType;
  final double? targetDistanceMeters;
  final Duration? targetDuration;
  final double walkingSpeedKmh;
  final int variantCount;

  /// Incremented when user asks for fresh alternatives.
  final int seedOffset;

  /// Effective target distance in meters, converting duration + speed if needed.
  double get effectiveTargetDistanceMeters {
    if (goalType == WalkGoalType.distance) {
      return targetDistanceMeters ?? 5000;
    }
    final minutes = (targetDuration ?? const Duration(minutes: 60)).inSeconds / 60.0;
    final metersPerMinute = (walkingSpeedKmh * 1000.0) / 60.0;
    return minutes * metersPerMinute;
  }

  /// Estimated duration based on effective distance and user walking speed.
  Duration get effectiveTargetDuration {
    if (goalType == WalkGoalType.duration && targetDuration != null) {
      return targetDuration!;
    }
    final hours = effectiveTargetDistanceMeters / (walkingSpeedKmh * 1000.0);
    return Duration(seconds: (hours * 3600).round());
  }
}
