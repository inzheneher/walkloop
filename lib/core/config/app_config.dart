/// Compile-time configuration injected via `--dart-define`.
abstract final class AppConfig {
  static const String orsApiKey = String.fromEnvironment('ORS_API_KEY');

  static bool get hasOrsApiKey => orsApiKey.trim().isNotEmpty;

  static const double defaultWalkingSpeedKmh = 5.0;
  static const int defaultRouteVariants = 3;
}
