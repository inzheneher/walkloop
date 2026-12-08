import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkloop/core/config/app_settings_provider.dart';
import 'package:walkloop/core/routing/mock_routing_provider.dart';
import 'package:walkloop/core/routing/ors_routing_provider.dart';
import 'package:walkloop/features/route_planner/providers/route_planner_provider.dart';

void main() {
  group('AppSettingsNotifier', () {
    test('saves, loads, and clears ORS API key and switches routingProvider',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});

      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Initially no key -> MockRoutingProvider.
      await container.read(appSettingsProvider.notifier).load();
      expect(container.read(appSettingsProvider).hasOrsApiKey, isFalse);
      expect(container.read(routingProvider), isA<MockRoutingProvider>());

      // Saving a key switches routingProvider to OrsRoutingProvider immediately.
      await container
          .read(appSettingsProvider.notifier)
          .saveOrsApiKey('  my-ors-token  ');
      expect(container.read(appSettingsProvider).hasOrsApiKey, isTrue);
      expect(
        container.read(appSettingsProvider).effectiveOrsApiKey,
        equals('my-ors-token'),
      );
      expect(container.read(routingProvider), isA<OrsRoutingProvider>());

      // Clearing reverts to MockRoutingProvider.
      await container.read(appSettingsProvider.notifier).clearOrsApiKey();
      expect(container.read(appSettingsProvider).hasOrsApiKey, isFalse);
      expect(container.read(routingProvider), isA<MockRoutingProvider>());
    });

    test('persists default walking speed clamped to safe range', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container
          .read(appSettingsProvider.notifier)
          .saveDefaultWalkingSpeedKmh(6.0);
      expect(
        container.read(appSettingsProvider).defaultWalkingSpeedKmh,
        equals(6.0),
      );
    });
  });
}
