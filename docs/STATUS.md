# WalkLoop — Cross-Agent Status & Handoff Board

> **Rule for all agents (Antigravity, Claude Code, Codex):**
> Read this file at the start of every session and update it before ending your session.

## Current Phase
**Phase 2 — Route Planner & OpenRouteService Integration** (Phase 1 completed)

## Completed
- **Phase 0 complete**: Flutter 3.50.1 scaffold (`android/`, `ios/`, `macos/`), dependencies, Android permissions, multi-agent configs, initial commit pushed to `git@github.com:inzheneher/walkloop.git`.
- **Phase 1 complete**:
  - Created Riverpod state & providers in `lib/features/route_planner/providers/route_planner_provider.dart` (`locationServiceProvider`, `routingProvider`, `RoutePlannerState`, `RoutePlannerNotifier`).
  - Built reusable OpenStreetMap widget in `lib/features/map/presentation/walk_map_view.dart` (`flutter_map`, OSM tiles with custom `userAgentPackageName`, GPS blue dot, A/B route pins, polyline layer ready for Phase 2).
  - Updated `lib/features/route_planner/presentation/route_planner_screen.dart` with full-screen map, `Петля A → A` / `Из A в B` mode toggle, A/B tap target chips, GPS recenter FAB, `A = GPS` quick snap, and graceful permission-denied banner.
  - Added unit tests in `test/features/route_planner/providers/route_planner_provider_test.dart` and updated `test/widget_test.dart`.
  - Verified `flutter analyze` (0 issues) and `flutter test` (7/7 passed).

## Next Up (Phase 2)
1. Add route planner bottom panel controls:
   - Goal toggle: `Дистанция (км)` vs `Время (мин)` + walking speed input/slider (default `5.0 km/h`).
   - «Построить маршруты» button triggering `routingProvider.generateRoutes(request)`.
2. Implement `OrsRoutingProvider` in `lib/core/routing/ors_routing_provider.dart`:
   - Loop mode (`A -> A`) via ORS `/v2/directions/foot-walking/geojson` with `round_trip` (3 distinct seeds).
   - Point-to-point detour mode (`A -> B`) via iterative waypoint/ellipse algorithm (3 variants).
   - Graceful fallback to `MockRoutingProvider` when `ORS_API_KEY` is not provided (with subtle UI badge).
3. Render all 3 generated variants simultaneously on `WalkMapView` and add bottom variant cards (distance + estimated duration) to switch the active route.
4. Add unit tests for ORS GeoJSON parsing and `A -> B` detour waypoint math.

## Known Blockers / Notes
- Flutter 3.50 deprecates `package:flutter/material.dart` in favor of `package:material_ui/material_ui.dart` (documented in `AGENTS.md`).
- `ORS_API_KEY` is needed to test real street routing in Phase 2 (`flutter run --dart-define=ORS_API_KEY=...`); without it, `MockRoutingProvider` works offline.

## Last Session Handoff
- **Date**: 2026-12-08
- **Agent**: Antigravity
- **Summary**: Completed Phase 1 (OpenStreetMap `WalkMapView`, Riverpod `RoutePlannerNotifier`, GPS auto-locate + recenter, A/B tap placement, permission fallback, 7/7 tests passing, 0 analyzer issues). Ready to start Phase 2.
