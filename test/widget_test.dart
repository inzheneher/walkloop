import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:walkloop/app/app.dart';
import 'package:walkloop/core/location/location_service.dart';
import 'package:walkloop/features/route_planner/providers/route_planner_provider.dart';

class _StubLocationService extends LocationService {
  @override
  Future<Position?> getCurrentPosition() async => null;
}

void main() {
  testWidgets('WalkLoopApp defaults to English for unsupported/EN locales',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          locationServiceProvider.overrideWithValue(_StubLocationService()),
        ],
        child: const WalkLoopApp(locale: Locale('de')),
      ),
    );
    await tester.pump();

    expect(find.text('Loop A → A'), findsOneWidget);
    expect(find.text('A to B'), findsOneWidget);
    expect(find.text('Build 3 routes'), findsOneWidget);
  });

  testWidgets('WalkLoopApp uses Russian when device locale is ru',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          locationServiceProvider.overrideWithValue(_StubLocationService()),
        ],
        child: const WalkLoopApp(locale: Locale('ru')),
      ),
    );
    await tester.pump();

    expect(find.text('Петля A → A'), findsOneWidget);
    expect(find.text('Из A в B'), findsOneWidget);
    expect(find.text('Построить 3 маршрута'), findsOneWidget);
  });
}
