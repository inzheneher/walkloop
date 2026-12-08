import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/models/walk_route.dart';
import 'package:walkloop/features/route_planner/providers/route_planner_provider.dart';

class WalkSessionState {
  const WalkSessionState({
    this.isActive = false,
    this.activeRoute,
    this.mode = WalkMode.loop,
    this.startPoint,
    this.endPoint,
    this.currentPosition,
    this.headingDegrees,
    this.walkedTrail = const <LatLng>[],
    this.walkedDistanceMeters = 0,
    this.elapsed = Duration.zero,
    this.followUser = true,
    this.trackingError,
  });

  final bool isActive;
  final WalkRoute? activeRoute;
  final WalkMode mode;
  final LatLng? startPoint;
  final LatLng? endPoint;
  final LatLng? currentPosition;
  final double? headingDegrees;
  final List<LatLng> walkedTrail;
  final double walkedDistanceMeters;
  final Duration elapsed;
  final bool followUser;
  final String? trackingError;

  double get walkedDistanceKm => walkedDistanceMeters / 1000.0;

  double get progress {
    final planned = activeRoute?.distanceMeters ?? 0;
    if (planned <= 0) {
      return 0;
    }
    return (walkedDistanceMeters / planned).clamp(0.0, 1.0);
  }

  WalkSessionState copyWith({
    bool? isActive,
    WalkRoute? activeRoute,
    bool clearActiveRoute = false,
    WalkMode? mode,
    LatLng? startPoint,
    bool clearStartPoint = false,
    LatLng? endPoint,
    bool clearEndPoint = false,
    LatLng? currentPosition,
    double? headingDegrees,
    bool clearHeading = false,
    List<LatLng>? walkedTrail,
    double? walkedDistanceMeters,
    Duration? elapsed,
    bool? followUser,
    String? trackingError,
    bool clearTrackingError = false,
  }) {
    return WalkSessionState(
      isActive: isActive ?? this.isActive,
      activeRoute:
          clearActiveRoute ? null : (activeRoute ?? this.activeRoute),
      mode: mode ?? this.mode,
      startPoint: clearStartPoint ? null : (startPoint ?? this.startPoint),
      endPoint: clearEndPoint ? null : (endPoint ?? this.endPoint),
      currentPosition: currentPosition ?? this.currentPosition,
      headingDegrees:
          clearHeading ? null : (headingDegrees ?? this.headingDegrees),
      walkedTrail: walkedTrail ?? this.walkedTrail,
      walkedDistanceMeters: walkedDistanceMeters ?? this.walkedDistanceMeters,
      elapsed: elapsed ?? this.elapsed,
      followUser: followUser ?? this.followUser,
      trackingError:
          clearTrackingError ? null : (trackingError ?? this.trackingError),
    );
  }
}

class WalkSessionNotifier extends Notifier<WalkSessionState> {
  static const Distance _distance = Distance();
  static const double _minTrailStepMeters = 1.5;

  StreamSubscription<Position>? _positionSubscription;
  Timer? _elapsedTimer;
  DateTime? _startedAt;

  @override
  WalkSessionState build() {
    ref.onDispose(_cancelTracking);
    return const WalkSessionState();
  }

  void startWalk({
    required WalkRoute route,
    required WalkMode mode,
    required LatLng startPoint,
    LatLng? endPoint,
    LatLng? initialPosition,
  }) {
    _cancelTracking();
    _startedAt = DateTime.now();

    state = WalkSessionState(
      isActive: true,
      activeRoute: route,
      mode: mode,
      startPoint: startPoint,
      endPoint: endPoint,
      currentPosition: initialPosition,
      walkedTrail: initialPosition != null
          ? <LatLng>[initialPosition]
          : const <LatLng>[],
      walkedDistanceMeters: 0,
      elapsed: Duration.zero,
      followUser: true,
    );

    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final startedAt = _startedAt;
      if (!state.isActive || startedAt == null) {
        return;
      }
      state = state.copyWith(elapsed: DateTime.now().difference(startedAt));
    });

    final locationService = ref.read(locationServiceProvider);
    _positionSubscription = locationService.watchPosition().listen(
      onPositionUpdate,
      onError: (_) {
        if (!state.isActive) {
          return;
        }
        state = state.copyWith(
          trackingError: 'Потерян сигнал GPS. Ожидание координат...',
        );
      },
    );
  }

  void onPositionUpdate(Position position) {
    if (!state.isActive) {
      return;
    }

    final nextPoint = LatLng(position.latitude, position.longitude);
    final updatedTrail = List<LatLng>.of(state.walkedTrail);
    var updatedDistance = state.walkedDistanceMeters;

    if (updatedTrail.isEmpty) {
      updatedTrail.add(nextPoint);
    } else {
      final stepMeters =
          _distance.as(LengthUnit.Meter, updatedTrail.last, nextPoint);
      if (stepMeters >= _minTrailStepMeters) {
        updatedTrail.add(nextPoint);
        updatedDistance += stepMeters;
      }
    }

    final validHeading =
        position.heading > 0 && position.heading <= 360 ? position.heading : null;

    state = state.copyWith(
      currentPosition: nextPoint,
      headingDegrees: validHeading ?? state.headingDegrees,
      walkedTrail: updatedTrail,
      walkedDistanceMeters: updatedDistance,
      clearTrackingError: true,
    );
  }

  void setFollowUser(bool follow) {
    if (state.followUser == follow) {
      return;
    }
    state = state.copyWith(followUser: follow);
  }

  void stopWalk() {
    _cancelTracking();
    state = const WalkSessionState();
  }

  void _cancelTracking() {
    unawaited(_positionSubscription?.cancel());
    _positionSubscription = null;
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
    _startedAt = null;
  }
}

final walkSessionProvider =
    NotifierProvider<WalkSessionNotifier, WalkSessionState>(
  WalkSessionNotifier.new,
);
