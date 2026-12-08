import 'package:latlong2/latlong.dart';

class WalkRoute {
  const WalkRoute({
    required this.id,
    required this.label,
    required this.points,
    required this.distanceMeters,
    required this.estimatedDuration,
  });

  final String id;
  final String label;
  final List<LatLng> points;
  final double distanceMeters;
  final Duration estimatedDuration;

  double get distanceKm => distanceMeters / 1000.0;
}
