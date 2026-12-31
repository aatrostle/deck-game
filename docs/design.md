# Game design

This document captures high-level game direction. Engine and platform requirements are maintained separately in [engine-requirements.md](engine-requirements.md). The initial lobby-to-challenge session flow is in [challenge-flow.md](challenge-flow.md).

## Current priority

Get a first end-to-end play test working (menu, lobby, free flight for testing, one challenge, scores, back to lobby), then refine individual details. Owner direction, 2026-12-31. Order and progress: [roadmap (#30)](https://github.com/aatrostle/deck-game/issues/30).

## Current direction

- 3D game targeting Steam Deck first, Windows PC second; macOS is a low-priority future target.
- Local couch co-op for 1–4 players.
- Players form a lobby from the main menu, choose a challenge, and are spawned into it.
- Starting a challenge loads the main island world, enables/configures that challenge, and spawns players at its configured starting locations.
- Completing a challenge shows a score screen, then returns the group to the persistent lobby.
- The score screen shows both each player's round score and cumulative session total; totals accumulate across challenges.
- Returning to the main menu prompts for confirmation to close the lobby; confirming closes it and resets session scores.
- If any player leaves, the entire lobby is disbanded and session scores are reset; remaining players do not continue alone.
- Large island world containing multiple challenge locations/configurations; players are not currently expected to explore the island to discover challenges.
- Stylized, low-poly visual direction inspired by Pilotwings 64, modestly modernized.
- Initial island environments include exposed daytime terrain, water, vegetation, buildings, roads and paths; no caves or underground areas.
- A player who hits the water crashes. For now they respawn at the starting spot ([#20](https://github.com/aatrostle/deck-game/issues/20)).
- Tentative, not final: in multiplayer a crashed player may be out for the rest of the round; playing solo, a crash may restart the round.
- A free flight mode will be used for testing before challenges exist.
- Players fly with a jetpack that can hover. Pushing the left stick forward leans and moves them forward (owner, 2026-12-31).
- The first placeholder challenge is a timed ring course: rings in order, a faster finish scores more (owner, 2026-12-31).
- Gameplay genre, further challenges and final scoring rules remain open.

See [engine-requirements.md](engine-requirements.md) for confirmed engine capabilities, platform targets, rendering constraints, input, split-screen, world and weather requirements.
