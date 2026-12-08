# WalkLoop — Cross-Agent Status & Handoff Board

> **Rule for all agents (Antigravity, Claude Code, Codex):**
> Read this file at the start of every session and update it before ending your session.

## Current Phase
**Phase 3 — Walk Session Mode (MVP)** (Phase 2 completed)

## Completed
- **Phase 0 complete**: Flutter 3.50.1 scaffold (`android/`, `ios/`, `macos/`), dependencies, Android permissions, multi-agent configs, pushed to `git@github.com:inzheneher/walkloop.git`.
- **Phase 1 complete** (`a379a80`): OpenStreetMap `WalkMapView`, Riverpod `RoutePlannerNotifier`, GPS auto-locate + recenter, A/B tap placement, permission fallback.
- **Phase 2 complete**:
  - Added pure geographic helper `lib/core/routing/detour_waypoint_calculator.dart` for `A -> B` detour waypoint generation (left arc, right arc, 2-point wide arc) and damped iterative offset refinement.
  - Implemented `lib/core/routing/ors_routing_provider.dart`:
    - Loop mode (`A -> A`) via ORS `/v2/directions/foot-walking/geojson` `round_trip` across 3 distinct seeds (rotating on regenerate).
    - Point-to-point detour mode (`A -> B`) with up to 2 refinement iterations to hit target distance within ±10%.
    - GeoJSON parsing and duration calculation using the user's configured walking speed.
  - Updated `lib/core/models/walk_request.dart` and `lib/core/routing/mock_routing_provider.dart` with `seedOffset` rotation.
  - Extended `lib/features/route_planner/providers/route_planner_provider.dart` with goal type (`distance` / `duration`), target distance/duration, walking speed, `generateRoutes()`, `selectRoute()`, and `clearRoutes()`.
  - Upgraded `lib/features/map/presentation/walk_map_view.dart` (selected route rendered on top with white border casing) and `lib/features/route_planner/presentation/route_planner_screen.dart` (goal sliders, speed chips, `DEMO` badge when no ORS key, 3 selectable route variant cards, auto-fit camera bounds).
  - Added unit tests in `test/core/routing/ors_routing_provider_test.dart` and extended `test/features/route_planner/providers/route_planner_provider_test.dart`.
  - Verified `flutter analyze` (0 issues) and `flutter test` (14/14 passed).

## Next Up (Phase 3)
1. Create `lib/features/walk_session/providers/walk_session_provider.dart` managing active `WalkRoute`, foreground `LocationService.watchPosition()` stream, live heading/position, walked breadcrumb trail (`List<LatLng>`), accumulated walked distance, elapsed timer, and `followUser` toggle.
2. Add «Начать прогулку» CTA in `RoutePlannerScreen` when a route is selected.
3. Build active walk view/HUD in `lib/features/walk_session/presentation/` (selected route only, live GPS dot + heading arrow, thin walked trail polyline, recenter/follow toggle, elapsed time & walked distance, Finish button — intentionally no turn-by-turn prompts).
4. Add unit tests for walked distance accumulation and session lifecycle.

## Known Blockers / Notes
- Phase 2 changes are ready to commit and push.
- Pass `--dart-define=ORS_API_KEY=...` to `flutter run` to test real street routing via OpenRouteService; without it, `MockRoutingProvider` (`DEMO` badge) is active.

## Last Session Handoff
- **Date**: 2026-12-08
- **Agent**: Antigravity
- **Summary**: Committed Phase 1 (`a379a80`) and completed Phase 2 (ORS `round_trip` + `A -> B` iterative detour routing, planner goal/speed controls, 3-variant map & card selector, 14/14 tests passing, 0 analyzer issues). Ready to commit Phase 2 and start Phase 3 (Walk Session Mode).
