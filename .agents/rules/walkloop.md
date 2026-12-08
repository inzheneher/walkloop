---
trigger: always_on
description: WalkLoop project rules and cross-agent handoff protocol for Antigravity.
---

# WalkLoop Workspace Rule

- Treat `AGENTS.md` at the repository root as the canonical specification for architecture, stack, and coding conventions.
- Always read `docs/STATUS.md` before starting implementation work and update it before finishing your turn/session.
- Do not introduce code-generation packages (`build_runner`, `freezed`, `riverpod_generator`) or turn-by-turn navigation prompts unless explicitly requested by the user.
- Keep all routing backends behind `RoutingProvider` in `lib/core/routing/routing_provider.dart`.
