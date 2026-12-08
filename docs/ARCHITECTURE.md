# WalkLoop Architecture

## 1. High-Level Structure (Feature-First)

```text
lib/
├── main.dart
├── app/
│   ├── app.dart                  # MaterialApp + Theme + root entry
│   └── theme.dart                # Material 3 light/dark themes
├── core/
│   ├── config/
│   │   └── app_config.dart       # --dart-define keys & defaults
│   ├── location/
│   │   └── location_service.dart # geolocator permissions & foreground stream
│   ├── models/
│   │   ├── walk_request.dart     # Start/end, Loop vs A->B, Distance vs Duration
│   │   └── walk_route.dart       # Polyline points, distance, estimated duration
│   └── routing/
│       ├── routing_provider.dart      # Abstract RoutingProvider contract
│       ├── ors_routing_provider.dart  # OpenRouteService implementation
│       └── mock_routing_provider.dart # Offline synthetic routes for dev/tests
└── features/
    ├── map/
    │   └── presentation/         # Reusable flutter_map canvas, route & user layers
    ├── route_planner/
    │   ├── providers/            # Riverpod Notifier for planner inputs & 3 routes
    │   └── presentation/         # Planner screen, mode/goal controls, variant cards
    └── walk_session/
        ├── providers/            # Riverpod Notifier for active walk tracking
        └── presentation/         # Walk HUD (time, distance, recenter, stop)
```

## 2. State Management (Riverpod)

- Use classic `NotifierProvider` / `AsyncNotifierProvider` from `flutter_riverpod` (no codegen).
- Core providers:
  - `routingProvider` — returns `OrsRoutingProvider` when `AppConfig.hasOrsApiKey` is true, otherwise `MockRoutingProvider` (with a visible indicator in UI).
  - `locationServiceProvider` — singleton `LocationService`.
  - `routePlannerProvider` — manages `start`, `end`, `WalkMode`, `WalkGoalType`, target distance/duration, walking speed, generated `List<WalkRoute>`, and `selectedRouteId`.
  - `walkSessionProvider` — manages active `WalkRoute`, `isWalking`, live `Position` (lat/lng + heading), `walkedTrail: List<LatLng>`, `walkedMeters`, `elapsedDuration`, and `followUser` flag.

## 3. Routing Algorithms

All routing calls use the `foot-walking` profile behind `RoutingProvider`.

### A. Distance / Duration Normalization

- If user selects **Distance**: `targetMeters = distanceKm * 1000`.
- If user selects **Duration**: `targetMeters = (minutes / 60) * walkingSpeedKmh * 1000` (default speed: `5.0 km/h`, editable by user).

### B. Loop Mode (`A -> A`)

- Call OpenRouteService `POST /v2/directions/foot-walking/geojson` with:
  ```json
  {
    "coordinates": [[startLng, startLat]],
    "options": {
      "round_trip": {
        "length": 5000,
        "points": 4,
        "seed": 1
      }
    }
  }
  ```
- Request 3 distinct seeds (e.g. randomized or offset seeds) in parallel (respecting ORS rate limits) to produce 3 distinct loop directions around `start`.
- Deduplicate/filter if two variants overlap heavily.

### C. Point-to-Point Detour Mode (`A -> B`)

- Let `directMeters = distance(A, B)`.
- If `targetMeters <= directMeters * 1.15`, request the direct walking route `A -> B` (and optionally 2 slight left/right alternatives).
- Otherwise, generate 3 candidate detours (e.g., bowing left, right, and wider-left/asymmetric from the `A -> B` axis):
  1. Compute midpoint `M` of `A` and `B` and perpendicular bearing `θ ± 90°`.
  2. Estimate initial perpendicular offset `h` using an ellipse approximation with a street-tortuosity factor (`~1.3`).
  3. Request `POST /v2/directions/foot-walking/geojson` with `[A, waypoint(s), B]`.
  4. If actual route distance differs from `targetMeters` by more than ±10%, scale `h` proportionally (`h_next = h * (targetMeters / actualMeters)`) and run 1–2 refinement iterations.
  5. Return the best 3 distinct variants sorted by closeness to `targetMeters`.

## 4. Walk Mode (MVP)

- Foreground-only GPS tracking (`LocationService.watchPosition()`).
- Displays:
  - Selected planned route polyline (highlighted).
  - Live user position dot + heading cone/arrow.
  - Thin breadcrumb polyline of actually walked path.
  - Floating "Recenter on me" button (disables auto-follow when user pans manually, re-enables on tap).
  - Compact top/bottom stats bar: elapsed time, walked distance, planned distance, and "Finish walk" button.
- No turn-by-turn prompts in MVP (intentional design choice).
