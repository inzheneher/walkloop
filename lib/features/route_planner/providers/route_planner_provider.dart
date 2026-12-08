import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:walkloop/core/config/app_config.dart';
import 'package:walkloop/core/location/location_service.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/models/walk_route.dart';
import 'package:walkloop/core/routing/mock_routing_provider.dart';
import 'package:walkloop/core/routing/ors_routing_provider.dart';
import 'package:walkloop/core/routing/routing_provider.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

final routingProvider = Provider<RoutingProvider>((ref) {
  if (AppConfig.hasOrsApiKey) {
    return OrsRoutingProvider(apiKey: AppConfig.orsApiKey);
  }
  return const MockRoutingProvider();
});

enum MapTapTarget {
  start,
  end,
}

class RoutePlannerState {
  const RoutePlannerState({
    required this.startPoint,
    this.endPoint,
    this.currentLocation,
    this.mode = WalkMode.loop,
    this.goalType = WalkGoalType.distance,
    this.targetDistanceKm = 5.0,
    this.targetDurationMinutes = 60,
    this.walkingSpeedKmh = AppConfig.defaultWalkingSpeedKmh,
    this.tapTarget = MapTapTarget.start,
    this.isLocating = false,
    this.locationError,
    this.routes = const <WalkRoute>[],
    this.selectedRouteId,
  });

  /// Neutral fallback center before GPS resolves (Berlin Mitte).
  static const LatLng defaultCenter = LatLng(52.5200, 13.4050);

  final LatLng startPoint;
  final LatLng? endPoint;
  final LatLng? currentLocation;
  final WalkMode mode;
  final WalkGoalType goalType;
  final double targetDistanceKm;
  final int targetDurationMinutes;
  final double walkingSpeedKmh;
  final MapTapTarget tapTarget;
  final bool isLocating;
  final String? locationError;
  final List<WalkRoute> routes;
  final String? selectedRouteId;

  RoutePlannerState copyWith({
    LatLng? startPoint,
    LatLng? endPoint,
    bool clearEndPoint = false,
    LatLng? currentLocation,
    WalkMode? mode,
    WalkGoalType? goalType,
    double? targetDistanceKm,
    int? targetDurationMinutes,
    double? walkingSpeedKmh,
    MapTapTarget? tapTarget,
    bool? isLocating,
    String? locationError,
    bool clearLocationError = false,
    List<WalkRoute>? routes,
    String? selectedRouteId,
    bool clearSelectedRouteId = false,
  }) {
    return RoutePlannerState(
      startPoint: startPoint ?? this.startPoint,
      endPoint: clearEndPoint ? null : (endPoint ?? this.endPoint),
      currentLocation: currentLocation ?? this.currentLocation,
      mode: mode ?? this.mode,
      goalType: goalType ?? this.goalType,
      targetDistanceKm: targetDistanceKm ?? this.targetDistanceKm,
      targetDurationMinutes:
          targetDurationMinutes ?? this.targetDurationMinutes,
      walkingSpeedKmh: walkingSpeedKmh ?? this.walkingSpeedKmh,
      tapTarget: tapTarget ?? this.tapTarget,
      isLocating: isLocating ?? this.isLocating,
      locationError:
          clearLocationError ? null : (locationError ?? this.locationError),
      routes: routes ?? this.routes,
      selectedRouteId: clearSelectedRouteId
          ? null
          : (selectedRouteId ?? this.selectedRouteId),
    );
  }
}

class RoutePlannerNotifier extends Notifier<RoutePlannerState> {
  @override
  RoutePlannerState build() {
    return const RoutePlannerState(
      startPoint: RoutePlannerState.defaultCenter,
    );
  }

  /// Requests current GPS position. If [snapStartPoint] is true (default),
  /// updates start point A to the resolved GPS position as well.
  Future<LatLng?> loadCurrentLocation({bool snapStartPoint = true}) async {
    state = state.copyWith(isLocating: true, clearLocationError: true);
    try {
      final position =
          await ref.read(locationServiceProvider).getCurrentPosition();
      if (position == null) {
        state = state.copyWith(
          isLocating: false,
          locationError:
              'Нет доступа к геолокации. Вы можете выбрать точку старта тапом по карте.',
        );
        return null;
      }

      final gpsPoint = LatLng(position.latitude, position.longitude);
      state = state.copyWith(
        isLocating: false,
        currentLocation: gpsPoint,
        startPoint: snapStartPoint ? gpsPoint : state.startPoint,
        clearLocationError: true,
      );
      return gpsPoint;
    } catch (_) {
      state = state.copyWith(
        isLocating: false,
        locationError:
            'Не удалось определить GPS. Вы можете выбрать точку старта тапом по карте.',
      );
      return null;
    }
  }

  void setMode(WalkMode mode) {
    if (mode == state.mode) {
      return;
    }
    if (mode == WalkMode.loop) {
      state = state.copyWith(
        mode: mode,
        tapTarget: MapTapTarget.start,
        clearEndPoint: true,
        routes: const <WalkRoute>[],
        clearSelectedRouteId: true,
      );
    } else {
      state = state.copyWith(
        mode: mode,
        tapTarget: MapTapTarget.end,
        routes: const <WalkRoute>[],
        clearSelectedRouteId: true,
      );
    }
  }

  void setTapTarget(MapTapTarget target) {
    if (state.mode == WalkMode.loop && target == MapTapTarget.end) {
      return;
    }
    state = state.copyWith(tapTarget: target);
  }

  void onMapTap(LatLng point) {
    if (state.mode == WalkMode.loop || state.tapTarget == MapTapTarget.start) {
      state = state.copyWith(
        startPoint: point,
        routes: const <WalkRoute>[],
        clearSelectedRouteId: true,
      );
      return;
    }

    state = state.copyWith(
      endPoint: point,
      routes: const <WalkRoute>[],
      clearSelectedRouteId: true,
    );
  }

  void resetStartToCurrentLocation() {
    final gps = state.currentLocation;
    if (gps == null) {
      return;
    }
    state = state.copyWith(
      startPoint: gps,
      routes: const <WalkRoute>[],
      clearSelectedRouteId: true,
    );
  }
}

final routePlannerProvider =
    NotifierProvider<RoutePlannerNotifier, RoutePlannerState>(
  RoutePlannerNotifier.new,
);
