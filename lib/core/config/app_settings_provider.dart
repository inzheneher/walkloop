import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkloop/core/config/app_config.dart';

class AppSettingsState {
  const AppSettingsState({
    this.savedOrsApiKey = '',
    this.defaultWalkingSpeedKmh = AppConfig.defaultWalkingSpeedKmh,
    this.isLoaded = false,
  });

  final String savedOrsApiKey;
  final double defaultWalkingSpeedKmh;
  final bool isLoaded;

  /// Prefers the in-app saved key; falls back to `--dart-define=ORS_API_KEY`.
  String get effectiveOrsApiKey {
    final saved = savedOrsApiKey.trim();
    if (saved.isNotEmpty) {
      return saved;
    }
    return AppConfig.orsApiKey.trim();
  }

  bool get hasOrsApiKey => effectiveOrsApiKey.isNotEmpty;

  bool get isUsingSavedKey => savedOrsApiKey.trim().isNotEmpty;

  AppSettingsState copyWith({
    String? savedOrsApiKey,
    double? defaultWalkingSpeedKmh,
    bool? isLoaded,
  }) {
    return AppSettingsState(
      savedOrsApiKey: savedOrsApiKey ?? this.savedOrsApiKey,
      defaultWalkingSpeedKmh:
          defaultWalkingSpeedKmh ?? this.defaultWalkingSpeedKmh,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const String _orsApiKeyPref = 'walkloop.ors_api_key';
  static const String _defaultSpeedPref = 'walkloop.default_speed_kmh';

  @override
  AppSettingsState build() {
    unawaited(load());
    return const AppSettingsState();
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedKey = prefs.getString(_orsApiKeyPref) ?? '';
      final savedSpeed = prefs.getDouble(_defaultSpeedPref) ??
          AppConfig.defaultWalkingSpeedKmh;
      state = state.copyWith(
        savedOrsApiKey: savedKey,
        defaultWalkingSpeedKmh: savedSpeed.clamp(2.5, 8.0),
        isLoaded: true,
      );
    } catch (_) {
      state = state.copyWith(isLoaded: true);
    }
  }

  Future<void> saveOrsApiKey(String apiKey) async {
    final trimmed = apiKey.trim();
    final prefs = await SharedPreferences.getInstance();
    if (trimmed.isEmpty) {
      await prefs.remove(_orsApiKeyPref);
    } else {
      await prefs.setString(_orsApiKeyPref, trimmed);
    }
    state = state.copyWith(savedOrsApiKey: trimmed, isLoaded: true);
  }

  Future<void> clearOrsApiKey() => saveOrsApiKey('');

  Future<void> saveDefaultWalkingSpeedKmh(double speedKmh) async {
    final clamped = speedKmh.clamp(2.5, 8.0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_defaultSpeedPref, clamped);
    state = state.copyWith(defaultWalkingSpeedKmh: clamped, isLoaded: true);
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
  AppSettingsNotifier.new,
);
