import 'dart:math' as math;

import 'package:latlong2/latlong.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/models/walk_route.dart';
import 'package:walkloop/core/routing/routing_provider.dart';

/// Deterministic offline routing provider for UI development and tests.
/// Generates synthetic geometric loops or detours matching the requested distance.
class MockRoutingProvider implements RoutingProvider {
  const MockRoutingProvider();

  static const Distance _distance = Distance();

  @override
  Future<List<WalkRoute>> generateRoutes(WalkRequest request) async {
    final targetMeters = request.effectiveTargetDistanceMeters;
    final variants = <WalkRoute>[];

    for (var i = 0; i < request.variantCount; i++) {
      final bearingOffset =
          ((i * (360.0 / request.variantCount)) + (request.seedOffset * 37.0)) %
              360.0;
      final points = request.mode == WalkMode.loop
          ? _buildSyntheticLoop(request.start, targetMeters, bearingOffset)
          : _buildSyntheticDetour(
              request.start,
              request.end!,
              targetMeters,
              i + request.seedOffset,
            );

      final actualMeters = _polylineLengthMeters(points);
      final durationSeconds =
          (actualMeters / (request.walkingSpeedKmh * 1000.0) * 3600.0).round();

      variants.add(
        WalkRoute(
          id: 'mock-${i + 1}',
          label: 'Вариант ${i + 1}',
          points: points,
          distanceMeters: actualMeters,
          estimatedDuration: Duration(seconds: durationSeconds),
        ),
      );
    }

    return variants;
  }

  List<LatLng> _buildSyntheticLoop(
    LatLng start,
    double targetMeters,
    double baseBearingDeg,
  ) {
    // Approximate a 4-point loop whose perimeter ~= targetMeters.
    final legMeters = targetMeters / 4.2;
    final p1 = _distance.offset(start, legMeters, baseBearingDeg % 360);
    final p2 = _distance.offset(p1, legMeters, (baseBearingDeg + 90) % 360);
    final p3 = _distance.offset(p2, legMeters, (baseBearingDeg + 180) % 360);
    return <LatLng>[start, p1, p2, p3, start];
  }

  List<LatLng> _buildSyntheticDetour(
    LatLng start,
    LatLng end,
    double targetMeters,
    int variantIndex,
  ) {
    final directMeters = _distance.as(LengthUnit.Meter, start, end);
    final extraMeters = math.max(200.0, (targetMeters - directMeters) / 2.0);
    final mid = LatLng(
      (start.latitude + end.latitude) / 2.0,
      (start.longitude + end.longitude) / 2.0,
    );
    final bearing = _distance.bearing(start, end);
    final sideBearing = switch (variantIndex % 3) {
      0 => (bearing + 90) % 360,
      1 => (bearing - 90 + 360) % 360,
      _ => (bearing + 45) % 360,
    };
    final apex = _distance.offset(mid, extraMeters * 0.75, sideBearing);
    return <LatLng>[start, apex, end];
  }

  double _polylineLengthMeters(List<LatLng> points) {
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += _distance.as(LengthUnit.Meter, points[i - 1], points[i]);
    }
    return total;
  }
}
