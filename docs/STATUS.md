# WalkLoop — Cross-Agent Status & Handoff Board

> **Rule for all agents (Antigravity, Claude Code, Codex):**
> Read this file at the start of every session and update it before ending your session.

## Current Phase
**Phase 4 — Post-MVP & Multi-Platform Polish** (Android MVP Phases 0–3 completed!)

## Completed
- **Phase 0 complete**: Flutter 3.50.1 scaffold (`android/`, `ios/`, `macos/`), dependencies, Android permissions, multi-agent configs, pushed to `git@github.com:inzheneher/walkloop.git`.
- **Phase 1 complete** (`a379a80`): OpenStreetMap `WalkMapView`, Riverpod `RoutePlannerNotifier`, GPS auto-locate + recenter, A/B tap placement, permission fallback.
- **Phase 2 complete** (`499f0b2`): OpenRouteService `OrsRoutingProvider` (using `https://api.heigit.org/openrouteservice`), `DetourWaypointCalculator` (`A -> B` iterative detour math), planner goal/speed controls, 3-variant map & card selector.
- **Phase 3 complete (Android MVP)** (`359c1df`): Walk session mode, GPS trail tracking, map `+`/`-` zoom controls, pushed to GitHub.
- **Phase 4 (in progress)**:
  - Added `shared_preferences` and `lib/core/config/app_settings_provider.dart` (`AppSettingsNotifier`) to persist ORS API key & default walking speed on-device.
  - Added `lib/features/settings/presentation/settings_screen.dart` (accessible via ⚙️ button or tapping the `DEMO` badge) with clipboard paste, show/hide toggle, instant switch between `OrsRoutingProvider` and `MockRoutingProvider`.
  - Added `test/core/config/app_settings_provider_test.dart`.
  - Added EN (default) / RU localization via `lib/core/l10n/app_strings.dart` and `MaterialApp` locale resolution (follows device locale, falls back to English for all non-Russian locales); verified with widget tests (`18/18 passed`).
  - Fixed ORS `round_trip` distance outliers (`0cbf2a1`) with strict `[0.85x .. 1.10x]` acceptance bounds, retry-with-scaling, and `points: 3`.
  - Added auto-appearing Compass / Reset-North button in `WalkMapView` and session route-generation history (`‹ Set N / M ›`) in `RoutePlannerNotifier` / `RoutePlannerScreen`.
  - Generated and installed WalkLoop minimal WL app icon (`assets/icon/app_icon.png`) for Android (default + adaptive), iOS, and macOS via `flutter_launcher_icons`.

## Next Up (Phase 4)
1. Commit & push Phase 3 (`git push`).
2. Real-world field test on Android device (or simulated GPX route playback in Android Emulator Extended Controls → Location → Routes).
3. Optional polish items:
   - Keep screen awake during walk (`wakelock_plus`) or optional Android foreground service for screen-off tracking.
   - Local `.env` launch helper script so `ORS_API_KEY` doesn't need to be typed manually.
   - iOS / macOS entitlements & `Info.plist` location permission strings once Xcode is installed.
   - Route preferences (parks/waterfronts, compass direction selector, optional turn-by-turn toggle).

## Known Blockers / Notes
- ORS base URL must be `https://api.heigit.org/openrouteservice` (legacy `api.openrouteservice.org` returns HTTP 410 Gone).
- Flutter 3.50 deprecates `package:flutter/material.dart` in favor of `package:material_ui/material_ui.dart`.

## Last Session Handoff
- **Date**: 2026-12-08
- **Agent**: Antigravity
- **Summary**: Committed Phase 2 (`499f0b2`) and completed Phase 3 (Walk Session Mode with live GPS dot + heading, walked trail, HUD metrics, auto-follow toggle, Finish flow, 15/15 tests passing, 0 analyzer issues). Android MVP is feature-complete!
