# WalkLoop — Agent Instructions (Single Source of Truth)

This file is the canonical instruction set for **all** AI coding agents working on this repository (**Antigravity**, **Claude Code**, **Codex**). Keep agent-specific files (`CLAUDE.md`, `GEMINI.md`, `.agents/rules/walkloop.md`) thin so there is zero drift.

## 1. Project Overview

**WalkLoop** is a cross-platform Flutter app (starting on **Android**, targeting **iOS** and **macOS** next) that generates walking routes by target **distance** or **duration**:

- **Loop mode (`A -> A`)**: generate 3 distinct walking loops from current GPS or a tapped point on the map.
- **Point-to-point detour mode (`A -> B`)**: generate 3 walking routes of target distance/time between two points (even if close together).
- **Walk mode (MVP)**: show the selected route, live GPS dot with heading, "recenter on me" button, elapsed time/distance, and thin walked breadcrumb trail.
- **Intentional product rule (MVP)**: **no turn-by-turn navigation prompts**. Figuring out turns while seeing the route and your live dot on the map is part of the walk experience (optional prompts may be added as a future setting).

## 2. Session Start & Handoff Protocol (Multi-Agent Workflow)

Because the user switches between Antigravity, Claude Code, and Codex depending on daily limits:

1. **Before writing code**, read `docs/STATUS.md` to see the exact current state, active milestone, blockers, and last handoff notes.
2. **Keep changes small, self-contained, and verified** (`flutter analyze` and `flutter test` must pass before finishing).
3. **Before ending your session**, update `docs/STATUS.md` with:
   - what you completed (with file paths),
   - what is next,
   - any new blockers, env requirements, or open decisions.
4. **Never commit secrets** (`.env`, API keys, keystores). API keys are injected via `--dart-define=ORS_API_KEY=...`.

## 3. Tech Stack & Architecture Rules

- **Framework**: Flutter 3.50+ (Dart 3.14+, Material 3 via `package:material_ui/material_ui.dart` — do not import deprecated `package:flutter/material.dart`).
- **Maps**: `flutter_map` + OpenStreetMap tiles + `latlong2`.
- **Location**: `geolocator` (foreground-only in MVP; no background service yet).
- **State management**: `flutter_riverpod` using classic `NotifierProvider` / `AsyncNotifierProvider` (**do not** introduce `riverpod_generator` / `build_runner` unless explicitly approved).
- **Routing backend**: behind `lib/core/routing/routing_provider.dart` (`RoutingProvider` interface).
  - Primary implementation: `OrsRoutingProvider` (OpenRouteService `foot-walking`).
  - Offline/dev fallback: `MockRoutingProvider`.
- **Directory layout** (feature-first):
  - `lib/app/` — root widget, theme, router.
  - `lib/core/` — shared config, domain models, `routing/`, `location/`.
  - `lib/features/map/` — reusable map canvas, markers, route polylines, user dot.
  - `lib/features/route_planner/` — mode/goal controls, route generation state, 3-variant selector.
  - `lib/features/walk_session/` — active walk state, live GPS tracking, breadcrumb trail, stats overlay.
  - `test/` — mirrors `lib/` structure.

Read `docs/ARCHITECTURE.md` and `docs/ROADMAP.md` for algorithm details and milestone scope.

## 4. Coding & Quality Conventions

- Follow `analysis_options.yaml` strictly (no `print`, single quotes, explicit return types, `const` where possible).
- Keep business logic and routing math in pure Dart classes under `lib/core/` so it is unit-testable without Flutter widgets.
- Write unit tests for any new routing math, distance/time conversion, or provider state transitions.
- Platform readiness: avoid Android-only assumptions in `lib/` (keep platform permissions/config inside `android/`, `ios/`, `macos/`).

## 5. Standard Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=ORS_API_KEY=your_key_here
```
