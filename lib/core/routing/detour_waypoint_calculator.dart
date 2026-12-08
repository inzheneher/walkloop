import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Pure geographic helper for computing intermediate waypoints for A -> B
/// walking detours that approximate a target distance longer than direct A -> B.
class DetourWaypointCalculator {
  const DetourWaypointCalculator({
    this.tortuosityFactor = 1.30,
  });

  static const Distance _distance = Distance();

  /// Typical ratio between real street walking distance and straight-line distance.
  final double tortuosityFactor;

  /// Estimates the initial perpendicular offset `h` (in meters) from the A -> B
  /// chord midpoint so that `A -> waypoint -> B` along streets approximates
  /// [targetDistanceMeters].
  double estimateInitialOffsetMeters({
    required LatLng start,
    required LatLng end,
    required double targetDistanceMeters,
  }) {
    final directMeters = _distance.as(LengthUnit.Meter, start, end);
    final effectiveTarget = targetDistanceMeters / tortuosityFactor;
    if (effectiveTarget <= directMeters) {
      return 0;
    }

    final halfChord = directMeters / 2.0;
    final halfPath = effectiveTarget / 2.0;
    final squared = (halfPath * halfPath) - (halfChord * halfChord);
    if (squared <= 0) {
      return 0;
    }
    return math.sqrt(squared).clamp(120.0, 25000.0);
  }

  /// Computes 1 or 2 intermediate waypoints for variant [variantIndex]
  /// (`0`: left arc, `1`: right arc, `2`: two-point wide arc) given [offsetMeters].
  List<LatLng> buildWaypoints({
    required LatLng start,
    required LatLng end,
    required double offsetMeters,
    required int variantIndex,
  }) {
    if (offsetMeters <= 0) {
      return const <LatLng>[];
    }

    final directMeters = _distance.as(LengthUnit.Meter, start, end);
    // If A and B are practically the same spot, pick a clean synthetic bearing.
    final axisBearing = directMeters < 5
        ? ((variantIndex * 120.0) % 360.0)
        : _distance.bearing(start, end);

    final normalizedVariant = variantIndex % 3;
    if (normalizedVariant == 0) {
      final mid = _midpoint(start, end);
      final leftBearing = (axisBearing - 90.0 + 360.0) % 360.0;
      return <LatLng>[
        _distance.offset(mid, offsetMeters, leftBearing),
      ];
    }

    if (normalizedVariant == 1) {
      final mid = _midpoint(start, end);
      final rightBearing = (axisBearing + 90.0) % 360.0;
      return <LatLng>[
        _distance.offset(mid, offsetMeters, rightBearing),
      ];
    }

    // Variant 2: asymmetric two-waypoint loop/arc (tends to produce a nicer
    // rounded neighborhood walk rather than a sharp out-and-back triangle).
    final sideSign = (variantIndex ~/ 3).isEven ? 1.0 : -1.0;
    final perpBearing = (axisBearing + (90.0 * sideSign) + 360.0) % 360.0;
    final q1 = _interpolate(start, end, 0.30);
    final q2 = _interpolate(start, end, 0.70);
    final scaledOffset = offsetMeters * 0.78;
    return <LatLng>[
      _distance.offset(q1, scaledOffset, perpBearing),
      _distance.offset(q2, scaledOffset, perpBearing),
    ];
  }

  /// Refines [currentOffsetMeters] based on the ratio between [targetMeters]
  /// and [actualMeters] returned by the routing engine (damped to prevent oscillation).
  double refineOffsetMeters({
    required double currentOffsetMeters,
    required double targetMeters,
    required double actualMeters,
  }) {
    if (actualMeters <= 0 || currentOffsetMeters <= 0) {
      return currentOffsetMeters;
    }
    final rawRatio = targetMeters / actualMeters;
    // Damped scaling (blend 75% toward raw ratio) for stable convergence.
    final dampedRatio = 1.0 + (rawRatio - 1.0) * 0.75;
    return (currentOffsetMeters * dampedRatio).clamp(80.0, 30000.0);
  }

  LatLng _midpoint(LatLng a, LatLng b) => _interpolate(a, b, 0.5);

  LatLng _interpolate(LatLng a, LatLng b, double t) {
    return LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );
  }
}
