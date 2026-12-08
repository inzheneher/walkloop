import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/routing/detour_waypoint_calculator.dart';
import 'package:walkloop/core/routing/ors_routing_provider.dart';
import 'package:walkloop/core/routing/routing_provider.dart';

String _fakeGeoJson({
  required double distanceMeters,
  List<List<double>>? coords,
}) {
  return jsonEncode(<String, Object?>{
    'type': 'FeatureCollection',
    'features': <Map<String, Object?>>[
      <String, Object?>{
        'type': 'Feature',
        'properties': <String, Object?>{
          'summary': <String, Object?>{
            'distance': distanceMeters,
            'duration': distanceMeters / 1.4,
          },
        },
        'geometry': <String, Object?>{
          'type': 'LineString',
          'coordinates': coords ??
              <List<double>>[
                <double>[13.4050, 52.5200],
                <double>[13.4150, 52.5250],
                <double>[13.4050, 52.5200],
              ],
        },
      },
    ],
  });
}

void main() {
  group('DetourWaypointCalculator', () {
    const calculator = DetourWaypointCalculator();

    test('computes positive offset when target exceeds direct distance', () {
      const start = LatLng(52.5200, 13.4050);
      const end = LatLng(52.5210, 13.4050); // ~111 m apart

      final offset = calculator.estimateInitialOffsetMeters(
        start: start,
        end: end,
        targetDistanceMeters: 5000,
      );

      expect(offset, greaterThan(1000));
    });

    test('produces distinct waypoints across variants 0, 1, and 2', () {
      const start = LatLng(52.5200, 13.4050);
      const end = LatLng(52.5210, 13.4050);

      final w0 = calculator.buildWaypoints(
        start: start,
        end: end,
        offsetMeters: 1200,
        variantIndex: 0,
      );
      final w1 = calculator.buildWaypoints(
        start: start,
        end: end,
        offsetMeters: 1200,
        variantIndex: 1,
      );
      final w2 = calculator.buildWaypoints(
        start: start,
        end: end,
        offsetMeters: 1200,
        variantIndex: 2,
      );

      expect(w0, hasLength(1));
      expect(w1, hasLength(1));
      expect(w2, hasLength(2));
      expect(w0.first, isNot(equals(w1.first)));
    });

    test('scales offset up when actual route is shorter than target', () {
      final refined = calculator.refineOffsetMeters(
        currentOffsetMeters: 1000,
        targetMeters: 5000,
        actualMeters: 3500,
      );
      expect(refined, greaterThan(1000));
    });
  });

  group('OrsRoutingProvider', () {
    test('sends 3 distinct round_trip seeds in loop mode and uses user speed',
        () async {
      final seenSeeds = <int>[];
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], equals('test-key'));
        final payload = jsonDecode(request.body) as Map<String, Object?>;
        final options = payload['options']! as Map<String, Object?>;
        final roundTrip = options['round_trip']! as Map<String, Object?>;
        seenSeeds.add(roundTrip['seed']! as int);
        expect(roundTrip['length'], equals(4600));
        expect(roundTrip['points'], equals(3));

        return http.Response(_fakeGeoJson(distanceMeters: 5100), 200);
      });

      final provider = OrsRoutingProvider(apiKey: 'test-key', client: client);
      final routes = await provider.generateRoutes(
        const WalkRequest(
          start: LatLng(52.5200, 13.4050),
          mode: WalkMode.loop,
          goalType: WalkGoalType.distance,
          targetDistanceMeters: 5000,
          walkingSpeedKmh: 5.0,
          variantCount: 3,
        ),
      );

      expect(routes, hasLength(3));
      expect(seenSeeds.toSet(), hasLength(3));
      // 5100 m at 5 km/h = 3672 seconds (~61 min)
      expect(routes.first.estimatedDuration.inSeconds, closeTo(3672, 2));
    });

    test('rejects 13.4 km loop outlier and retries with scaled length',
        () async {
      final returnedDistances = <double>[13400, 5800, 4900, 5200, 4700];
      final requestedLengths = <int>[];
      var callIndex = 0;

      final client = MockClient((request) async {
        final payload = jsonDecode(request.body) as Map<String, Object?>;
        final options = payload['options']! as Map<String, Object?>;
        final roundTrip = options['round_trip']! as Map<String, Object?>;
        requestedLengths.add(roundTrip['length']! as int);

        final dist = returnedDistances[callIndex++];
        return http.Response(_fakeGeoJson(distanceMeters: dist), 200);
      });

      final provider = OrsRoutingProvider(apiKey: 'test-key', client: client);
      final routes = await provider.generateRoutes(
        const WalkRequest(
          start: LatLng(38.8620, -77.0590),
          mode: WalkMode.loop,
          goalType: WalkGoalType.distance,
          targetDistanceMeters: 5000,
          walkingSpeedKmh: 5.0,
          variantCount: 3,
        ),
      );

      expect(routes, hasLength(3));
      // All returned routes must be strictly inside [4250 m, 5500 m].
      for (final route in routes) {
        expect(route.distanceMeters, inInclusiveRange(4250, 5500));
      }
      // After the 13.4 km outlier, the next request should shrink requested length.
      expect(requestedLengths[1], lessThan(requestedLengths[0]));
    });

    test('refines A -> B detour when first attempt is too short', () async {
      var callCount = 0;
      final client = MockClient((request) async {
        callCount++;
        // First call per variant returns 3000m (outside ±10% of 5000m),
        // second call returns 4950m (within ±10%).
        final isFirstAttempt = callCount.isOdd;
        return http.Response(
          _fakeGeoJson(distanceMeters: isFirstAttempt ? 3000 : 4950),
          200,
        );
      });

      final provider = OrsRoutingProvider(apiKey: 'test-key', client: client);
      final routes = await provider.generateRoutes(
        const WalkRequest(
          start: LatLng(52.5200, 13.4050),
          end: LatLng(52.5210, 13.4050),
          mode: WalkMode.pointToPoint,
          goalType: WalkGoalType.distance,
          targetDistanceMeters: 5000,
          variantCount: 3,
        ),
      );

      expect(routes, hasLength(3));
      expect(callCount, equals(6)); // 2 attempts x 3 variants
      expect(routes.first.distanceMeters, equals(4950));
    });

    test('throws RoutingException on 403 invalid API key', () async {
      final client = MockClient((_) async => http.Response('Forbidden', 403));
      final provider = OrsRoutingProvider(apiKey: 'bad-key', client: client);

      await expectLater(
        () => provider.generateRoutes(
          const WalkRequest(
            start: LatLng(52.5200, 13.4050),
            mode: WalkMode.loop,
            goalType: WalkGoalType.distance,
            targetDistanceMeters: 5000,
          ),
        ),
        throwsA(isA<RoutingException>()),
      );
    });
  });
}
