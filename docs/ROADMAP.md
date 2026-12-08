# WalkLoop Roadmap

## Phase 0 — Environment & Project Bootstrap (Completed)
- [x] Create `/Users/inzheneher/LAB/walkloop` directory structure & Dart domain skeleton.
- [x] Set up multi-agent instructions (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.agents/rules/walkloop.md`) and `docs/STATUS.md`.
- [x] Install Flutter SDK via Homebrew (`docs/SETUP.md`).
- [x] Run `flutter create . --platforms=android,ios,macos --org com.inzheneher --project-name walkloop` (without `--overwrite`) and `flutter pub get`.
- [x] Configure Android location permissions in `android/app/src/main/AndroidManifest.xml`.
- [x] Verify `flutter analyze` (0 issues) and `flutter test` (3/3 passed).

## Phase 1 — Interactive Map & Location (Completed)
- [x] Integrate `flutter_map` with OpenStreetMap tiles in `features/map/`.
- [x] Show current GPS position as default start point (`A`).
- [x] Allow moving start point `A` and setting end point `B` by tapping on the map.
- [x] Add "Recenter on me" button and clean permission-denied fallback UI.

## Phase 2 — Route Planner & OpenRouteService Integration (Completed)
- [x] Build planner bottom sheet / panel:
  - Mode toggle: `Петля (A -> A)` vs `В точку Б (A -> B)`.
  - Goal toggle: `Дистанция (км)` vs `Время (мин)` + walking speed selector (default `5.0 km/h`).
  - "Построить маршруты" button.
- [x] Implement `OrsRoutingProvider`:
  - Loop mode via ORS `round_trip` (3 distinct variants).
  - Point-to-point detour mode (`A -> B`) via iterative waypoint/ellipse algorithm (3 variants).
- [x] Render all 3 route variants simultaneously on the map (distinct colors/opacity), selectable by tapping on bottom variant cards (showing distance + estimated duration).
- [x] Unit tests for ORS response parsing and `A -> B` waypoint/scaling math.

## Phase 3 — Walk Session Mode (MVP — Completed)
- [x] Add "Начать прогулку" button for the selected route.
- [x] Transition map into active walk mode:
  - Highlight active route, hide unselected variants.
  - Live GPS dot with heading + auto-follow toggle ("Центрировать на мне").
  - Thin breadcrumb trail of walked path.
  - Live HUD: elapsed time, walked distance, progress bar, Finish button.
- [x] Unit tests for walk session distance accumulation and state transitions.

## Phase 4 — Post-MVP & Multi-Platform Polish
- [ ] Run & polish on **iOS** and **macOS** (Info.plist / macOS entitlements for location & network).
- [ ] Optional route quality preferences (parks/waterfronts, fewer dead-ends, compass direction picker).
- [ ] Optional foreground service / background GPS tracking for screen-off walks.
- [ ] Optional toggleable turn-by-turn cues (off by default to preserve "explore on your own" mode).
