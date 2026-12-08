import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:walkloop/core/l10n/app_strings.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/models/walk_route.dart';

class WalkMapView extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final unselectedPolylines = <Polyline>[];
    final selectedPolylines = <Polyline>[];

    for (var i = 0; i < routes.length; i++) {
      final route = routes[i];
      final isSelected = route.id == selectedRouteId;
      final baseColor = colorForVariant(i);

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
      if (walkedTrail.length >= 2)
        Polyline(
          points: walkedTrail,
          strokeWidth: 3.5,
          color: const Color(0xFF0288D1),
        ),
    ];

    final markers = <Marker>[
      Marker(
        point: startPoint,
        width: 44,
        height: 44,
        alignment: Alignment.topCenter,
        child: const _RoutePin(
          label: 'A',
          color: Color(0xFF2E7D32),
        ),
      ),
      if (mode == WalkMode.pointToPoint && endPoint != null)
        Marker(
          point: endPoint!,
          width: 44,
          height: 44,
          alignment: Alignment.topCenter,
          child: const _RoutePin(
            label: 'B',
            color: Color(0xFFD84315),
          ),
        ),
      if (currentLocation != null && userHeadingDegrees != null)
        Marker(
          point: currentLocation!,
          width: 36,
          height: 36,
          alignment: Alignment.center,
          child: Transform.rotate(
            angle: userHeadingDegrees! * (math.pi / 180.0),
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
          mapController: mapController,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: initialZoom,
            minZoom: 3,
            maxZoom: 19,
            onTap: onTap == null ? null : (_, point) => onTap!(point),
            onPositionChanged: (_, hasGesture) {
              if (hasGesture) {
                onUserPan?.call();
              }
            },
          ),
          children: <Widget>[
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.inzheneher.walkloop',
            ),
            if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
            if (currentLocation != null)
              CircleLayer(
                circles: <CircleMarker>[
                  CircleMarker(
                    point: currentLocation!,
                    radius: 22,
                    color: const Color(0xFF1E88E5).withValues(alpha: 0.2),
                    borderColor: const Color(0xFF1E88E5).withValues(alpha: 0.4),
                    borderStrokeWidth: 1,
                  ),
                  CircleMarker(
                    point: currentLocation!,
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
            child: _ZoomControls(
              onZoomIn: () => _stepZoom(1.0),
              onZoomOut: () => _stepZoom(-1.0),
            ),
          ),
        ),
      ],
    );
  }

  void _stepZoom(double delta) {
    final camera = mapController.camera;
    final nextZoom = (camera.zoom + delta).clamp(3.0, 19.0);
    mapController.move(camera.center, nextZoom);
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
