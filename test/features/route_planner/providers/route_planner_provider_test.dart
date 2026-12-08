import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:walkloop/core/location/location_service.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/features/route_planner/providers/route_planner_provider.dart';

class _FakeLocationService extends LocationService {
  _FakeLocationService(this.position);

  final Position? position;

  @override
  Future<Position?> getCurrentPosition() async => position;
}

Position _makePosition(double lat, double lng) {
  return Position(
    latitude: lat,
    longitude: lng,
    timestamp: DateTime(2026, 12, 8),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 1,
    heading: 0,
    headingAccuracy: 1,
    speed: 0,
    speedAccuracy: 1,
  );
}

void main() {
  group('RoutePlannerNotifier', () {
    test('loads current GPS and snaps start point A by default', () async {
      final container = ProviderContainer(
        overrides: <Override>[
          locationServiceProvider.overrideWithValue(
            _FakeLocationService(_makePosition(40.7128, -74.0060)),
          ),
        ],
      );
      addTearDown(container.dispose);

      final result = await container
          .read(routePlannerProvider.notifier)
          .loadCurrentLocation();

      final state = container.read(routePlannerProvider);
      expect(result, equals(const LatLng(40.7128, -74.0060)));
      expect(state.currentLocation, equals(const LatLng(40.7128, -74.0060)));
      expect(state.startPoint, equals(const LatLng(40.7128, -74.0060)));
      expect(state.locationError, isNull);
    });

    test('sets graceful locationError when GPS permission is denied', () async {
      final container = ProviderContainer(
        overrides: <Override>[
          locationServiceProvider.overrideWithValue(
            _FakeLocationService(null),
          ),
        ],
      );
      addTearDown(container.dispose);

      final result = await container
          .read(routePlannerProvider.notifier)
          .loadCurrentLocation();

      final state = container.read(routePlannerProvider);
      expect(result, isNull);
      expect(state.locationError, isNotNull);
      expect(state.isLocating, isFalse);
    });

    test('moves start A on map tap in loop mode', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      const tapped = LatLng(48.8566, 2.3522);
      container.read(routePlannerProvider.notifier).onMapTap(tapped);

      final state = container.read(routePlannerProvider);
      expect(state.startPoint, equals(tapped));
      expect(state.endPoint, isNull);
    });

    test('sets end B on map tap after switching to pointToPoint mode', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(routePlannerProvider.notifier);
      notifier.setMode(WalkMode.pointToPoint);

      const destination = LatLng(48.8606, 2.3376);
      notifier.onMapTap(destination);

      final state = container.read(routePlannerProvider);
      expect(state.mode, equals(WalkMode.pointToPoint));
      expect(state.endPoint, equals(destination));
      expect(state.startPoint, equals(RoutePlannerState.defaultCenter));

      // Switching back to loop clears endPoint B.
      notifier.setMode(WalkMode.loop);
      expect(container.read(routePlannerProvider).endPoint, isNull);
    });

    test('generates 3 routes, selects first, and rotates seed on regenerate',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(routePlannerProvider.notifier);
      notifier.setGoalType(WalkGoalType.duration);
      notifier.setTargetDurationMinutes(60);
      notifier.setWalkingSpeedKmh(5.0);

      final firstBatch = await notifier.generateRoutes();
      expect(firstBatch, hasLength(3));

      final stateAfterFirst = container.read(routePlannerProvider);
      expect(stateAfterFirst.routes, hasLength(3));
      expect(stateAfterFirst.selectedRouteId, equals(firstBatch.first.id));
      expect(stateAfterFirst.effectiveDistanceKm, closeTo(5.0, 0.01));

      notifier.selectRoute(firstBatch[1].id);
      expect(
        container.read(routePlannerProvider).selectedRouteId,
        equals(firstBatch[1].id),
      );

      // Regenerating increments seedOffset, keeps previous batch in history,
      // and allows stepping back and forward without new API calls.
      final secondBatch = await notifier.generateRoutes();
      final stateAfterSecond = container.read(routePlannerProvider);
      expect(stateAfterSecond.seedOffset, equals(1));
      expect(stateAfterSecond.totalBatches, equals(2));
      expect(stateAfterSecond.activeHistoryIndex, equals(1));
      expect(stateAfterSecond.hasPreviousBatch, isTrue);
      expect(stateAfterSecond.hasNextBatch, isFalse);
      expect(
        secondBatch.first.points[1],
        isNot(equals(firstBatch.first.points[1])),
      );

      final restoredFirst = notifier.showPreviousRouteBatch();
      expect(restoredFirst.first.points[1], equals(firstBatch.first.points[1]));
      expect(container.read(routePlannerProvider).activeHistoryIndex, equals(0));
      expect(container.read(routePlannerProvider).hasNextBatch, isTrue);

      final restoredSecond = notifier.showNextRouteBatch();
      expect(
        restoredSecond.first.points[1],
        equals(secondBatch.first.points[1]),
      );
      expect(container.read(routePlannerProvider).activeHistoryIndex, equals(1));
    });
  });
}
