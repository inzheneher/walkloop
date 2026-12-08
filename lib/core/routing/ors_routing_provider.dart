import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/models/walk_route.dart';
import 'package:walkloop/core/routing/detour_waypoint_calculator.dart';
import 'package:walkloop/core/routing/routing_provider.dart';

/// OpenRouteService (`foot-walking`) routing implementation.
///
/// - Loop mode (`A -> A`): calls `/v2/directions/foot-walking/geojson` with
///   `options.round_trip.{length, points, seed}` across distinct seeds.
/// - Point-to-point detour mode (`A -> B`): uses [DetourWaypointCalculator]
///   to place 1–2 intermediate waypoints in 3 directions and iteratively scales
///   the offset (up to 2 refinements) to match target distance within ±10%.
class OrsRoutingProvider implements RoutingProvider {
  OrsRoutingProvider({
    required this.apiKey,
    http.Client? client,
    DetourWaypointCalculator? detourCalculator,
  })  : _client = client ?? http.Client(),
        _detourCalculator =
            detourCalculator ?? const DetourWaypointCalculator();

  final String apiKey;
  final http.Client _client;
  final DetourWaypointCalculator _detourCalculator;

  static const String baseUrl = 'https://api.heigit.org/openrouteservice';
  static final Uri _directionsUri =
      Uri.parse('$baseUrl/v2/directions/foot-walking/geojson');

  static const double _toleranceRatio = 0.10;
  static const int _maxDetourRefinements = 2;

  @override
  Future<List<WalkRoute>> generateRoutes(WalkRequest request) async {
    if (apiKey.trim().isEmpty) {
      throw const RoutingException(
        'ORS_API_KEY не задан. Передайте --dart-define=ORS_API_KEY=... для реального роутинга.',
      );
    }

    if (request.mode == WalkMode.loop) {
      return _generateLoopRoutes(request);
    }
    return _generateDetourRoutes(request);
  }

  Future<List<WalkRoute>> _generateLoopRoutes(WalkRequest request) async {
    final targetMeters = request.effectiveTargetDistanceMeters.clamp(500, 50000);
    final baseSeed = 1 + (request.seedOffset * 7);
    final routes = <WalkRoute>[];

    for (var i = 0; i < request.variantCount; i++) {
      final seed = baseSeed + (i * 13);
      final body = <String, Object?>{
        'coordinates': <List<double>>[
          <double>[request.start.longitude, request.start.latitude],
        ],
        'options': <String, Object?>{
          'round_trip': <String, Object?>{
            'length': targetMeters.round(),
            'points': 4,
            'seed': seed,
          },
        },
      };

      final parsed = await _requestRoute(
        body: body,
        id: 'ors-loop-$seed',
        label: 'Вариант ${i + 1}',
        walkingSpeedKmh: request.walkingSpeedKmh,
      );
      routes.add(parsed);
    }

    return routes;
  }

  Future<List<WalkRoute>> _generateDetourRoutes(WalkRequest request) async {
    final start = request.start;
    final end = request.end!;
    final targetMeters = request.effectiveTargetDistanceMeters;
    final initialOffset = _detourCalculator.estimateInitialOffsetMeters(
      start: start,
      end: end,
      targetDistanceMeters: targetMeters,
    );

    // If target distance is close to direct distance, return direct route + slight arcs.
    if (initialOffset <= 0) {
      final direct = await _requestWaypointsRoute(
        waypoints: <LatLng>[start, end],
        id: 'ors-direct-1',
        label: 'Прямой маршрут',
        walkingSpeedKmh: request.walkingSpeedKmh,
      );
      return <WalkRoute>[direct];
    }

    final candidates = <WalkRoute>[];
    for (var i = 0; i < request.variantCount; i++) {
      final variantIndex = i + (request.seedOffset * 3);
      var offset = initialOffset;
      WalkRoute? bestForVariant;

      for (var attempt = 0; attempt <= _maxDetourRefinements; attempt++) {
        final midpoints = _detourCalculator.buildWaypoints(
          start: start,
          end: end,
          offsetMeters: offset,
          variantIndex: variantIndex,
        );
        final route = await _requestWaypointsRoute(
          waypoints: <LatLng>[start, ...midpoints, end],
          id: 'ors-detour-${variantIndex + 1}-$attempt',
          label: 'Вариант ${i + 1}',
          walkingSpeedKmh: request.walkingSpeedKmh,
        );

        if (bestForVariant == null ||
            (route.distanceMeters - targetMeters).abs() <
                (bestForVariant.distanceMeters - targetMeters).abs()) {
          bestForVariant = route;
        }

        final errorRatio =
            (route.distanceMeters - targetMeters).abs() / targetMeters;
        if (errorRatio <= _toleranceRatio) {
          break;
        }

        offset = _detourCalculator.refineOffsetMeters(
          currentOffsetMeters: offset,
          targetMeters: targetMeters,
          actualMeters: route.distanceMeters,
        );
      }

      if (bestForVariant != null) {
        candidates.add(bestForVariant);
      }
    }

    candidates.sort(
      (a, b) => (a.distanceMeters - targetMeters)
          .abs()
          .compareTo((b.distanceMeters - targetMeters).abs()),
    );

    // Re-label cleanly after sorting by accuracy.
    return <WalkRoute>[
      for (var i = 0; i < candidates.length; i++)
        WalkRoute(
          id: candidates[i].id,
          label: 'Вариант ${i + 1}',
          points: candidates[i].points,
          distanceMeters: candidates[i].distanceMeters,
          estimatedDuration: candidates[i].estimatedDuration,
        ),
    ];
  }

  Future<WalkRoute> _requestWaypointsRoute({
    required List<LatLng> waypoints,
    required String id,
    required String label,
    required double walkingSpeedKmh,
  }) {
    final coordinates = waypoints
        .map((p) => <double>[p.longitude, p.latitude])
        .toList(growable: false);
    return _requestRoute(
      body: <String, Object?>{'coordinates': coordinates},
      id: id,
      label: label,
      walkingSpeedKmh: walkingSpeedKmh,
    );
  }

  Future<WalkRoute> _requestRoute({
    required Map<String, Object?> body,
    required String id,
    required String label,
    required double walkingSpeedKmh,
  }) async {
    final http.Response response;
    try {
      response = await _client.post(
        _directionsUri,
        headers: <String, String>{
          'Authorization': apiKey,
          'Content-Type': 'application/json; charset=utf-8',
          'Accept': 'application/geo+json, application/json',
        },
        body: jsonEncode(body),
      );
    } catch (error) {
      throw RoutingException('Ошибка сети при обращении к OpenRouteService.', error);
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const RoutingException(
        'OpenRouteService отклонил API-ключ (401/403). Проверьте ORS_API_KEY.',
      );
    }
    if (response.statusCode == 429) {
      throw const RoutingException(
        'Превышен лимит запросов OpenRouteService (429). Попробуйте через минуту.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw RoutingException(
        'OpenRouteService вернул ошибку HTTP ${response.statusCode}.',
      );
    }

    return parseGeoJsonRoute(
      responseBody: response.body,
      id: id,
      label: label,
      walkingSpeedKmh: walkingSpeedKmh,
    );
  }

  /// Parses an ORS GeoJSON directions response into a [WalkRoute].
  static WalkRoute parseGeoJsonRoute({
    required String responseBody,
    required String id,
    required String label,
    required double walkingSpeedKmh,
  }) {
    final decoded = jsonDecode(responseBody);
    if (decoded is! Map<String, Object?>) {
      throw const RoutingException('Некорректный JSON-ответ от OpenRouteService.');
    }

    final features = decoded['features'];
    if (features is! List<Object?> || features.isEmpty) {
      throw const RoutingException(
        'Не удалось построить пешеходный маршрут в этой точке.',
      );
    }

    final firstFeature = features.first;
    if (firstFeature is! Map<String, Object?>) {
      throw const RoutingException('Некорректный формат feature в ответе ORS.');
    }

    final geometry = firstFeature['geometry'];
    final properties = firstFeature['properties'];
    if (geometry is! Map<String, Object?> ||
        properties is! Map<String, Object?>) {
      throw const RoutingException('В ответе ORS отсутствуют geometry/properties.');
    }

    final rawCoords = geometry['coordinates'];
    if (rawCoords is! List<Object?> || rawCoords.length < 2) {
      throw const RoutingException('В ответе ORS слишком мало точек маршрута.');
    }

    final points = <LatLng>[];
    for (final entry in rawCoords) {
      if (entry is List<Object?> && entry.length >= 2) {
        final lng = (entry[0] as num).toDouble();
        final lat = (entry[1] as num).toDouble();
        points.add(LatLng(lat, lng));
      }
    }

    final summary = properties['summary'];
    final distanceMeters = summary is Map<String, Object?> &&
            summary['distance'] is num
        ? (summary['distance'] as num).toDouble()
        : _fallbackDistanceMeters(points);

    final durationSeconds =
        (distanceMeters / (walkingSpeedKmh * 1000.0) * 3600.0).round();

    return WalkRoute(
      id: id,
      label: label,
      points: points,
      distanceMeters: distanceMeters,
      estimatedDuration: Duration(seconds: durationSeconds),
    );
  }

  static double _fallbackDistanceMeters(List<LatLng> points) {
    const distance = Distance();
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += distance.as(LengthUnit.Meter, points[i - 1], points[i]);
    }
    return total;
  }
}
