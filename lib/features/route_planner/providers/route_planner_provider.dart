import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:walkloop/core/config/app_config.dart';
import 'package:walkloop/core/config/app_settings_provider.dart';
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
  final settings = ref.watch(appSettingsProvider);
  if (settings.hasOrsApiKey) {
    return OrsRoutingProvider(apiKey: settings.effectiveOrsApiKey);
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
    this.isGeneratingRoutes = false,
    this.routeError,
    this.seedOffset = 0,
    this.routeHistory = const <List<WalkRoute>>[],
    this.activeHistoryIndex = -1,
    this.selectedRouteId,
  });

  /// Neutral fallback center before GPS resolves (Berlin Mitte).
  static const LatLng defaultCenter = LatLng(52.5200, 13.4050);
  static const int maxHistoryBatches = 10;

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
  final bool isGeneratingRoutes;
  final String? routeError;
  final int seedOffset;
  final List<List<WalkRoute>> routeHistory;
  final int activeHistoryIndex;
  final String? selectedRouteId;

  List<WalkRoute> get routes {
    if (activeHistoryIndex < 0 || activeHistoryIndex >= routeHistory.length) {
      return const <WalkRoute>[];
    }
    return routeHistory[activeHistoryIndex];
  }

  bool get hasPreviousBatch => activeHistoryIndex > 0;
  bool get hasNextBatch =>
      activeHistoryIndex >= 0 && activeHistoryIndex < routeHistory.length - 1;
  int get totalBatches => routeHistory.length;

  bool get canGenerate =>
      !isGeneratingRoutes &&
      (mode == WalkMode.loop || endPoint != null);

  WalkRoute? get selectedRoute {
    if (routes.isEmpty) {
      return null;
    }
    for (final route in routes) {
      if (route.id == selectedRouteId) {
        return route;
      }
    }
    return routes.first;
  }

  /// Target distance in km (computed from duration + speed when in duration mode).
  double get effectiveDistanceKm {
    if (goalType == WalkGoalType.distance) {
      return targetDistanceKm;
    }
    return (targetDurationMinutes / 60.0) * walkingSpeedKmh;
  }

  /// Target duration in minutes (computed from distance + speed when in distance mode).
  int get effectiveDurationMinutes {
    if (goalType == WalkGoalType.duration) {
      return targetDurationMinutes;
    }
    return ((targetDistanceKm / walkingSpeedKmh) * 60.0).round();
  }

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
    bool? isGeneratingRoutes,
    String? routeError,
    bool clearRouteError = false,
    int? seedOffset,
    List<List<WalkRoute>>? routeHistory,
    int? activeHistoryIndex,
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
      isGeneratingRoutes: isGeneratingRoutes ?? this.isGeneratingRoutes,
      routeError: clearRouteError ? null : (routeError ?? this.routeError),
      seedOffset: seedOffset ?? this.seedOffset,
      routeHistory: routeHistory ?? this.routeHistory,
      activeHistoryIndex: activeHistoryIndex ?? this.activeHistoryIndex,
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
          locationError: 'location_permission_denied',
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
        locationError: 'location_unavailable',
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
        clearRouteError: true,
        routeHistory: const <List<WalkRoute>>[],
        activeHistoryIndex: -1,
        clearSelectedRouteId: true,
      );
    } else {
      state = state.copyWith(
        mode: mode,
        tapTarget: MapTapTarget.end,
        clearRouteError: true,
        routeHistory: const <List<WalkRoute>>[],
        activeHistoryIndex: -1,
        clearSelectedRouteId: true,
      );
    }
  }

  void setGoalType(WalkGoalType goalType) {
    if (goalType == state.goalType) {
      return;
    }
    state = state.copyWith(goalType: goalType, clearRouteError: true);
  }

  void setTargetDistanceKm(double km) {
    final clamped = km.clamp(1.0, 30.0);
    state = state.copyWith(targetDistanceKm: clamped, clearRouteError: true);
  }

  void setTargetDurationMinutes(int minutes) {
    final clamped = minutes.clamp(15, 300);
    state = state.copyWith(
      targetDurationMinutes: clamped,
      clearRouteError: true,
    );
  }

  void setWalkingSpeedKmh(double speedKmh) {
    final clamped = speedKmh.clamp(2.5, 8.0);
    state = state.copyWith(walkingSpeedKmh: clamped, clearRouteError: true);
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
        clearRouteError: true,
        routeHistory: const <List<WalkRoute>>[],
        activeHistoryIndex: -1,
        clearSelectedRouteId: true,
      );
      return;
    }

    state = state.copyWith(
      endPoint: point,
      clearRouteError: true,
      routeHistory: const <List<WalkRoute>>[],
      activeHistoryIndex: -1,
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
      clearRouteError: true,
      routeHistory: const <List<WalkRoute>>[],
      activeHistoryIndex: -1,
      clearSelectedRouteId: true,
    );
  }

  void selectRoute(String routeId) {
    state = state.copyWith(selectedRouteId: routeId);
  }

  List<WalkRoute> showPreviousRouteBatch() {
    if (!state.hasPreviousBatch) {
      return state.routes;
    }
    final nextIndex = state.activeHistoryIndex - 1;
    final batch = state.routeHistory[nextIndex];
    state = state.copyWith(
      activeHistoryIndex: nextIndex,
      selectedRouteId: batch.isNotEmpty ? batch.first.id : null,
    );
    return batch;
  }

  List<WalkRoute> showNextRouteBatch() {
    if (!state.hasNextBatch) {
      return state.routes;
    }
    final nextIndex = state.activeHistoryIndex + 1;
    final batch = state.routeHistory[nextIndex];
    state = state.copyWith(
      activeHistoryIndex: nextIndex,
      selectedRouteId: batch.isNotEmpty ? batch.first.id : null,
    );
    return batch;
  }

  void clearRoutes() {
    state = state.copyWith(
      routeHistory: const <List<WalkRoute>>[],
      activeHistoryIndex: -1,
      clearSelectedRouteId: true,
      clearRouteError: true,
    );
  }

  /// Generates walking route variants using the active [routingProvider].
  /// Returns the generated routes (or empty list on error) so the map can fit bounds.
  Future<List<WalkRoute>> generateRoutes() async {
    if (state.mode == WalkMode.pointToPoint && state.endPoint == null) {
      state = state.copyWith(
        routeError: 'select_end_point_first',
      );
      return const <WalkRoute>[];
    }

    final nextSeed = state.routes.isEmpty ? state.seedOffset : state.seedOffset + 1;
    state = state.copyWith(
      isGeneratingRoutes: true,
      clearRouteError: true,
      seedOffset: nextSeed,
    );

    final request = WalkRequest(
      start: state.startPoint,
      end: state.mode == WalkMode.pointToPoint ? state.endPoint : null,
      mode: state.mode,
      goalType: state.goalType,
      targetDistanceMeters: state.targetDistanceKm * 1000.0,
      targetDuration: Duration(minutes: state.targetDurationMinutes),
      walkingSpeedKmh: state.walkingSpeedKmh,
      variantCount: AppConfig.defaultRouteVariants,
      seedOffset: nextSeed,
    );

    try {
      final generated = await ref.read(routingProvider).generateRoutes(request);
      if (generated.isEmpty) {
        state = state.copyWith(isGeneratingRoutes: false);
        return generated;
      }

      final updatedHistory = List<List<WalkRoute>>.of(state.routeHistory)
        ..add(generated);
      if (updatedHistory.length > RoutePlannerState.maxHistoryBatches) {
        updatedHistory.removeAt(0);
      }

      state = state.copyWith(
        isGeneratingRoutes: false,
        routeHistory: updatedHistory,
        activeHistoryIndex: updatedHistory.length - 1,
        selectedRouteId: generated.first.id,
        clearRouteError: true,
      );
      return generated;
    } on RoutingException catch (error) {
      state = state.copyWith(
        isGeneratingRoutes: false,
        routeError: error.message,
      );
      return const <WalkRoute>[];
    } catch (_) {
      state = state.copyWith(
        isGeneratingRoutes: false,
        routeError: 'route_generation_failed',
      );
      return const <WalkRoute>[];
    }
  }
}

final routePlannerProvider =
    NotifierProvider<RoutePlannerNotifier, RoutePlannerState>(
  RoutePlannerNotifier.new,
);
