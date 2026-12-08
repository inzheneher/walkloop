import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/routing/mock_routing_provider.dart';

void main() {
  group('WalkRequest', () {
    test('converts duration and speed into effective distance', () {
      const request = WalkRequest(
        start: LatLng(52.52, 13.405),
        mode: WalkMode.loop,
        goalType: WalkGoalType.duration,
        targetDuration: Duration(minutes: 60),
        walkingSpeedKmh: 5.0,
      );

      expect(request.effectiveTargetDistanceMeters, closeTo(5000, 1));
    });
  });

  group('MockRoutingProvider', () {
    test('returns requested number of loop variants', () async {
      const provider = MockRoutingProvider();
      const request = WalkRequest(
        start: LatLng(52.52, 13.405),
        mode: WalkMode.loop,
        goalType: WalkGoalType.distance,
        targetDistanceMeters: 5000,
        variantCount: 3,
      );

      final routes = await provider.generateRoutes(request);
      expect(routes, hasLength(3));
      for (final route in routes) {
        expect(route.points.first, equals(request.start));
        expect(route.points.last, equals(request.start));
        expect(route.distanceMeters, greaterThan(0));
      }
    });
  });
}
