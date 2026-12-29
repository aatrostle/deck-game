# Game design

This document captures high-level game direction. Engine and platform requirements are maintained separately in [engine-requirements.md](engine-requirements.md). The initial lobby-to-challenge session flow is in [challenge-flow.md](challenge-flow.md).

## Current direction

- 3D game targeting Steam Deck first, Windows PC second; macOS is a low-priority future target.
- Local couch co-op for 1–4 players.
- Players form a lobby from the main menu, choose a challenge, and are spawned into it.
- Starting a challenge loads the main island world, enables/configures that challenge, and spawns players at its configured starting locations.
- Completing a challenge shows a score screen, then returns the group to the persistent lobby.
- Session scores accumulate across multiple challenges until the lobby is closed or its participants leave.
- Large island world containing multiple challenge locations/configurations; players are not currently expected to explore the island to discover challenges.
- Stylized, low-poly visual direction inspired by Pilotwings 64, modestly modernized.
- Initial island environments include exposed daytime terrain, water, vegetation, buildings, roads and paths; no caves or underground areas.
- Gameplay genre, core loop within individual challenges, challenge mechanics and scoring rules remain open.

See [engine-requirements.md](engine-requirements.md) for confirmed engine capabilities, platform targets, rendering constraints, input, split-screen, world and weather requirements.
