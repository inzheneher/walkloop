import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/models/walk_route.dart';

/// Contract for any walking route generation backend (ORS, GraphHopper, self-hosted, mock).
abstract interface class RoutingProvider {
  Future<List<WalkRoute>> generateRoutes(WalkRequest request);
}

class RoutingException implements Exception {
  const RoutingException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'RoutingException: $message';
}
