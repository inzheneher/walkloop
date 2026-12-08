import 'package:http/http.dart' as http;
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/models/walk_route.dart';
import 'package:walkloop/core/routing/routing_provider.dart';

/// OpenRouteService (`foot-walking`) routing implementation.
///
/// Phase 2 implementation plan (see docs/ARCHITECTURE.md):
/// - Loop mode: call `/v2/directions/foot-walking/geojson` with
///   `options.round_trip.{length, points, seed}` across distinct seeds.
/// - Point-to-point detour mode: generate candidate waypoints along an ellipse
///   around A and B, request walking routes, and iteratively scale offset
///   to match `request.effectiveTargetDistanceMeters` within ±10%.
class OrsRoutingProvider implements RoutingProvider {
  OrsRoutingProvider({
    required this.apiKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String apiKey;
  final http.Client _client;

  static const String baseUrl = 'https://api.openrouteservice.org';

  @override
  Future<List<WalkRoute>> generateRoutes(WalkRequest request) async {
    if (apiKey.trim().isEmpty) {
      throw const RoutingException(
        'ORS_API_KEY is missing. Pass --dart-define=ORS_API_KEY=... or use MockRoutingProvider.',
      );
    }

    // TODO(phase-2): Implement ORS round_trip and A->B detour generation using _client.
    throw UnimplementedError(
      'OrsRoutingProvider.generateRoutes is scheduled for Phase 2 (client: $_client).',
    );
  }
}
