import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:walkloop/core/l10n/app_strings.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/models/walk_route.dart';

class WalkMapView extends StatefulWidget {
  const WalkMapView({
    required this.mapController,
    required this.initialCenter,
    required this.startPoint,
    required this.mode,
    this.onTap,
    this.onUserPan,
    this.endPoint,
    this.currentLocation,
    this.userHeadingDegrees,
    this.routes = const <WalkRoute>[],
    this.selectedRouteId,
    this.walkedTrail = const <LatLng>[],
    this.initialZoom = 14.5,
    super.key,
  });

  final MapController mapController;
  final LatLng initialCenter;
  final LatLng startPoint;
  final LatLng? endPoint;
  final LatLng? currentLocation;
  final double? userHeadingDegrees;
  final WalkMode mode;
  final List<WalkRoute> routes;
  final String? selectedRouteId;
  final List<LatLng> walkedTrail;
  final double initialZoom;
  final ValueChanged<LatLng>? onTap;
  final VoidCallback? onUserPan;

  static const List<Color> routePalette = <Color>[
    Color(0xFF1B5E20),
    Color(0xFF1565C0),
    Color(0xFF8E24AA),
  ];

  static Color colorForVariant(int index) {
    return routePalette[index % routePalette.length];
  }

  @override
  State<WalkMapView> createState() => _WalkMapViewState();
}

class _WalkMapViewState extends State<WalkMapView> {
  double _rotationDegrees = 0;

  void _stepZoom(double delta) {
    final camera = widget.mapController.camera;
    final nextZoom = (camera.zoom + delta).clamp(3.0, 19.0);
    widget.mapController.move(camera.center, nextZoom);
  }

  void _resetNorth() {
    widget.mapController.rotate(0);
    if (_rotationDegrees != 0) {
      setState(() => _rotationDegrees = 0);
    }
  }

  bool get _isRotated {
    final normalized = ((_rotationDegrees % 360) + 360) % 360;
    return normalized > 1.0 && normalized < 359.0;
  }

  @override
  Widget build(BuildContext context) {
    final unselectedPolylines = <Polyline>[];
    final selectedPolylines = <Polyline>[];

    for (var i = 0; i < widget.routes.length; i++) {
      final route = widget.routes[i];
      final isSelected = route.id == widget.selectedRouteId;
      final baseColor = WalkMapView.colorForVariant(i);

      if (isSelected) {
        selectedPolylines.add(
          Polyline(
            points: route.points,
            strokeWidth: 9.0,
            color: Colors.white.withValues(alpha: 0.9),
          ),
        );
        selectedPolylines.add(
          Polyline(
            points: route.points,
            strokeWidth: 5.5,
            color: baseColor,
          ),
        );
      } else {
        unselectedPolylines.add(
          Polyline(
            points: route.points,
            strokeWidth: 4.0,
            color: baseColor.withValues(alpha: 0.42),
          ),
        );
      }
    }

    final polylines = <Polyline>[
      ...unselectedPolylines,
      ...selectedPolylines,
      if (widget.walkedTrail.length >= 2)
        Polyline(
          points: widget.walkedTrail,
          strokeWidth: 3.5,
          color: const Color(0xFF0288D1),
        ),
    ];

    final markers = <Marker>[
      Marker(
        point: widget.startPoint,
        width: 44,
        height: 44,
        alignment: Alignment.topCenter,
        child: const _RoutePin(
          label: 'A',
          color: Color(0xFF2E7D32),
        ),
      ),
      if (widget.mode == WalkMode.pointToPoint && widget.endPoint != null)
        Marker(
          point: widget.endPoint!,
          width: 44,
          height: 44,
          alignment: Alignment.topCenter,
          child: const _RoutePin(
            label: 'B',
            color: Color(0xFFD84315),
          ),
        ),
      if (widget.currentLocation != null && widget.userHeadingDegrees != null)
        Marker(
          point: widget.currentLocation!,
          width: 36,
          height: 36,
          alignment: Alignment.center,
          child: Transform.rotate(
            angle: widget.userHeadingDegrees! * (math.pi / 180.0),
            child: const Icon(
              Icons.navigation,
              size: 22,
              color: Color(0xFF0D47A1),
            ),
          ),
        ),
    ];

    return Stack(
      children: <Widget>[
        FlutterMap(
          mapController: widget.mapController,
          options: MapOptions(
            initialCenter: widget.initialCenter,
            initialZoom: widget.initialZoom,
            minZoom: 3,
            maxZoom: 19,
            onTap:
                widget.onTap == null ? null : (_, point) => widget.onTap!(point),
            onPositionChanged: (camera, hasGesture) {
              if (hasGesture) {
                widget.onUserPan?.call();
              }
              final nextRotation = camera.rotation;
              if ((nextRotation - _rotationDegrees).abs() > 0.5) {
                setState(() => _rotationDegrees = nextRotation);
              }
            },
          ),
          children: <Widget>[
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.inzheneher.walkloop',
            ),
            if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
            if (widget.currentLocation != null)
              CircleLayer(
                circles: <CircleMarker>[
                  CircleMarker(
                    point: widget.currentLocation!,
                    radius: 22,
                    color: const Color(0xFF1E88E5).withValues(alpha: 0.2),
                    borderColor:
                        const Color(0xFF1E88E5).withValues(alpha: 0.4),
                    borderStrokeWidth: 1,
                  ),
                  CircleMarker(
                    point: widget.currentLocation!,
                    radius: 7,
                    color: const Color(0xFF1E88E5),
                    borderColor: Colors.white,
                    borderStrokeWidth: 2.5,
                  ),
                ],
              ),
            MarkerLayer(markers: markers),
          ],
        ),
        Positioned(
          right: 12,
          top: 0,
          bottom: 0,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (_isRotated) ...<Widget>[
                  _CompassResetButton(
                    rotationDegrees: _rotationDegrees,
                    onTap: _resetNorth,
                  ),
                  const SizedBox(height: 8),
                ],
                _ZoomControls(
                  onZoomIn: () => _stepZoom(1.0),
                  onZoomOut: () => _stepZoom(-1.0),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CompassResetButton extends StatelessWidget {
  const _CompassResetButton({
    required this.rotationDegrees,
    required this.onTap,
  });

  final double rotationDegrees;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    return Material(
      elevation: 3,
      shape: const CircleBorder(),
      color: theme.colorScheme.surface.withValues(alpha: 0.94),
      child: IconButton(
        tooltip: strings.resetNorth,
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
        icon: Transform.rotate(
          angle: rotationDegrees * (math.pi / 180.0),
          child: const Icon(
            Icons.navigation,
            size: 20,
            color: Color(0xFFD32F2F),
          ),
        ),
      ),
    );
  }
}

class _ZoomControls extends StatelessWidget {
  const _ZoomControls({
    required this.onZoomIn,
    required this.onZoomOut,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(12),
      color: theme.colorScheme.surface.withValues(alpha: 0.92),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            tooltip: strings.zoomIn,
            onPressed: onZoomIn,
            icon: const Icon(Icons.add),
            visualDensity: VisualDensity.compact,
          ),
          Container(
            width: 24,
            height: 1,
            color: theme.colorScheme.outlineVariant,
          ),
          IconButton(
            tooltip: strings.zoomOut,
            onPressed: onZoomOut,
            icon: const Icon(Icons.remove),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _RoutePin extends StatelessWidget {
  const _RoutePin({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        Container(
          width: 3,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}
