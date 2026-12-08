# WalkLoop

Cross-platform Flutter app (Android first, then iOS & macOS) for generating walking routes by target **distance** or **duration**:

- **Loop mode (`A -> A`)**: generate 3 distinct walking loops from your current GPS location or any tapped point on the map.
- **Point-to-point detour mode (`A -> B`)**: generate 3 walking routes of a chosen distance/duration between any two points (even if they are 100 m apart).
- **Walk mode (MVP)**: live GPS position + heading on the map, recenter button, elapsed time/distance, and walked breadcrumb trail — intentionally without turn-by-turn voice/arrow prompts.

## Documentation

- [docs/SETUP.md](docs/SETUP.md) — Installing Flutter via Homebrew, bootstrapping platform folders, and running on Android.
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — Feature-first architecture, Riverpod conventions, and routing algorithms.
- [docs/ROADMAP.md](docs/ROADMAP.md) — Phased implementation plan.
- [docs/STATUS.md](docs/STATUS.md) — Living handoff board for switching between AI agents.
- [AGENTS.md](AGENTS.md) — Canonical instructions for AI coding agents (Antigravity, Claude Code, Codex).
