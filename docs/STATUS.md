# WalkLoop — Cross-Agent Status & Handoff Board

> **Rule for all agents (Antigravity, Claude Code, Codex):**
> Read this file at the start of every session and update it before ending your session.

## Current Phase
**Phase 1 — Interactive Map & Location** (Phase 0 completed)

## Completed
- **Phase 0 complete**:
  - Created `/Users/inzheneher/LAB/walkloop` with feature-first structure (`lib/app`, `lib/core`, `lib/features`, `test`).
  - Installed Flutter 3.50.1 (Dart 3.14.0) and generated `android/`, `ios/`, `macos/` platform folders.
  - Added dependencies (`flutter_riverpod`, `flutter_map`, `latlong2`, `geolocator`, `http`, `material_ui`).
  - Configured Android `INTERNET`, `ACCESS_FINE_LOCATION`, and `ACCESS_COARSE_LOCATION` permissions in `android/app/src/main/AndroidManifest.xml`.
  - Added starter domain models (`WalkRequest`, `WalkRoute`), `RoutingProvider` contract, `OrsRoutingProvider` stub, working `MockRoutingProvider`, and `LocationService`.
  - Verified `flutter analyze` (0 issues) and `flutter test` (3/3 tests passing).
  - Set up multi-agent configs: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.agents/rules/walkloop.md`, and `docs/*`.

## Next Up (Phase 1)
1. Build reusable OpenStreetMap widget in `lib/features/map/presentation/` using `flutter_map`.
2. Wire `LocationService` into Riverpod providers to center on current GPS and set default start point `A`.
3. Support moving start point `A` and picking optional end point `B` via map tap.
4. Add "Recenter on me" FAB and graceful permission-denied fallback UI.

## Known Blockers / Notes
- Flutter 3.50 deprecates `package:flutter/material.dart` in favor of `package:material_ui/material_ui.dart` (already added to `pubspec.yaml` and documented in `AGENTS.md`).
- `ORS_API_KEY` will be needed in Phase 2; `MockRoutingProvider` works offline for Phase 1–2 UI dev.

## Last Session Handoff
- **Date**: 2026-12-08
- **Agent**: Antigravity
- **Summary**: Completed Phase 0 bootstrap (`flutter create`, `flutter pub get`, Android location permissions, `material_ui` migration for Flutter 3.50, `flutter analyze` = 0 issues, `flutter test` = 3/3 passed). Repo is ready to begin Phase 1.
