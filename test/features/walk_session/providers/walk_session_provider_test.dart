import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:walkloop/core/location/location_service.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/models/walk_route.dart';
import 'package:walkloop/features/route_planner/providers/route_planner_provider.dart';
import 'package:walkloop/features/walk_session/providers/walk_session_provider.dart';

class _StreamLocationService extends LocationService {
  _StreamLocationService(this.controller);

  final StreamController<Position> controller;

  @override
  Stream<Position> watchPosition() => controller.stream;
}

Position _pos(double lat, double lng, {double heading = 0}) {
  return Position(
    latitude: lat,
    longitude: lng,
    timestamp: DateTime(2026, 12, 8),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 1,
    heading: heading,
    headingAccuracy: 5,
    speed: 1.4,
    speedAccuracy: 0.2,
  );
}

void main() {
  const sampleRoute = WalkRoute(
    id: 'route-1',
    label: 'Вариант 1',
    points: <LatLng>[
      LatLng(52.5200, 13.4050),
      LatLng(52.5250, 13.4100),
      LatLng(52.5200, 13.4050),
    ],
    distanceMeters: 5000,
    estimatedDuration: Duration(minutes: 60),
  );

  group('WalkSessionNotifier', () {
    test('tracks streamed GPS updates, accumulates distance, and filters jitter',
        () async {
      final controller = StreamController<Position>();
      addTearDown(controller.close);

      final container = ProviderContainer(
        overrides: <Override>[
          locationServiceProvider.overrideWithValue(
            _StreamLocationService(controller),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(walkSessionProvider.notifier);
      notifier.startWalk(
        route: sampleRoute,
        mode: WalkMode.loop,
        startPoint: const LatLng(52.5200, 13.4050),
        initialPosition: const LatLng(52.5200, 13.4050),
      );

      expect(container.read(walkSessionProvider).isActive, isTrue);
      expect(container.read(walkSessionProvider).walkedTrail, hasLength(1));

      // Tiny jitter (< 1.5 m) should not inflate trail or distance.
      controller.add(_pos(52.520001, 13.405001, heading: 90));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(walkSessionProvider).walkedTrail, hasLength(1));
      expect(container.read(walkSessionProvider).walkedDistanceMeters, equals(0));

      // Real movement (~111 m north) should append trail, add distance, and update heading.
      controller.add(_pos(52.5210, 13.4050, heading: 12));
      await Future<void>.delayed(Duration.zero);

      final state = container.read(walkSessionProvider);
      expect(state.walkedTrail, hasLength(2));
      expect(state.walkedDistanceMeters, closeTo(111, 5));
      expect(state.headingDegrees, equals(12));
      expect(state.progress, greaterThan(0.02));

      // Follow toggle and stopWalk reset cleanly.
      notifier.setFollowUser(false);
      expect(container.read(walkSessionProvider).followUser, isFalse);

      notifier.stopWalk();
      final afterStop = container.read(walkSessionProvider);
      expect(afterStop.isActive, isFalse);
      expect(afterStop.activeRoute, isNull);
      expect(afterStop.walkedTrail, isEmpty);
    });
  });
}
