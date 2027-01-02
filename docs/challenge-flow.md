# Lobby and challenge selection flow

Related work: [player input and device assignment (#7)](https://github.com/aatrostle/deck-game/issues/7), [island/challenge lifecycle (#9)](https://github.com/aatrostle/deck-game/issues/9), and [first challenge implementation (#28)](https://github.com/aatrostle/deck-game/issues/28).

_Status: confirmed flow, first placeholder version built. See [roadmap #30](https://github.com/aatrostle/deck-game/issues/30). Challenge rules are defined through [#27](https://github.com/aatrostle/deck-game/issues/27)._

## Confirmed session flow

1. Launch the game and arrive at the main menu.
2. Create a local lobby with one to four players.
3. Players join the lobby using their assigned input devices. Player assignment follows join order.
4. Select a challenge from the lobby/main-menu flow.
5. Start the selected play experience. For an individual challenge, load its selected world for that activity. For party mode, load the authored island once for the whole run, then attach each selected challenge runtime at its authored location. Spawn players at that runtime's configured per-player markers.
6. Complete the challenge and show a score screen displaying each player's score for the completed round and their updated cumulative session total.
7. Return to the same lobby with its participants and accumulated scores intact.
8. Allow the lobby to select another challenge and repeat the process; scores continue accumulating across as many rounds as the group chooses.
9. If a player attempts to return to the main menu, ask them to confirm that they want to close the lobby. Confirming closes the lobby and resets its session scores. Cancelling preserves the lobby and scores.
10. If any player leaves the lobby, disband the entire lobby and end the session. Reset all accumulated session scores; remaining players do not continue in a reduced lobby.

Closing or disbanding the lobby is the explicit boundary for the session and its cumulative scores. Persistent career records or cross-session leaderboards are not currently required.

Players do not need to explore the island to discover or activate challenges. The lobby is persistent across challenge rounds; completing one challenge does not by itself end the session.

## Architectural implications

- The local lobby/player roster exists before a challenge is selected and persists between challenge rounds.
- Player identity and input-device assignment should remain stable across menu/lobby, challenge, score-screen and subsequent challenge transitions.
- Cumulative session scores belong to the lobby/session layer, not to an individual challenge instance. A challenge reports its result to the session; the session retains and aggregates results across rounds.
- Keep per-challenge results distinguishable from cumulative session totals. The score screen must show both the completed round's score and the updated cumulative total for each player.
- Challenge selection should identify a challenge definition/configuration, not hardcode a particular scene transition into menu UI.
- Each challenge definition declares inclusive minimum and maximum lobby sizes. The selection menu visibly marks and skips unavailable challenges; campaign route construction must exclude any challenge whose player-count bounds do not include the campaign lobby size. The coordinator repeats the eligibility check as a runtime safety guard.
- Starting an individual challenge loads its selected world for that activity. Starting party mode loads the authored island once for the full route; each route stop attaches a new challenge runtime and removes the previous one without unloading the island.
- A challenge definition's location path resolves relative to the instantiated world root. Runtime geometry/checkpoints/spawn markers are local to that anchor; player spawn markers are converted to world transforms only after the runtime is attached. Each player gets an explicit configured start; do not use one shared hard-coded world spawn for all players.
- Challenge completion updates round/party results and standings. Party transitions keep the world alive; returning to the lobby ends the party run and releases it. Session roster and cumulative lobby totals survive until lobby closure/disband.
- Challenge configuration identifies its runtime scene, optional location anchor, optional Environment override/effect scenes, and challenge-specific spawn markers. The coordinator owns activation/teardown; the runtime owns temporary gameplay nodes. Environment overrides are applied to the world's existing `WorldEnvironment`, restored on challenge teardown, and never mutate shared Environment resources in place. Challenge effects are freed with the runtime.
- The challenge runtime should initialize and cleanly tear down without coupling its lifecycle to menu UI or the lifetime of the party world. A stop teardown removes its runtime/effects but leaves the party world and Session intact.
- After an individual challenge's score screen, return to the persistent lobby/session. In party mode, show the stop result and transition to the next route stop while retaining the same world; return to the lobby only after the route/final boss ends. Do not rebuild the lobby or reset cumulative scores.
- Returning to the main menu is a lobby-closing action that requires explicit confirmation. Confirming closure ends the session and resets its scores; cancelling leaves the lobby/session intact.
- Any player leaving disbands the entire lobby, ends the session, and resets its scores. The implementation does not support a reduced lobby continuing after one participant leaves.
- Local players participate in the selected challenge as one lobby. There is no current requirement for players to enter separate challenges independently.
- Per-challenge weather is selected at challenge load; dynamic weather transitions are not required.

## Current implementation (verified in code)

- The menu/lobby/selection/round/results flow is in `scripts/game.gd`; screens are placeholders.
- `Session` persists the roster and cumulative totals outside each round. It has four slots, join-order assignment, reserved disconnected slots, and deterministic reclaim when identical controller identities are ambiguous.
- `ChallengeDef` resources in `data/` name a world scene, optional location, runtime scene, optional environment and effect scene, and tuning. The challenge list is hard-coded in `game.gd`.
- `scripts/challenge_coordinator.gd` owns the world, the current stop's runtime, players and views, and records points into `Session`. A run can hold several stops in one world; this is covered by `tests/challenge_test.gd`.
- The menu only offers single challenges, each a one-stop run. There is no party mode or route yet.
- Campaign/party route selection is not implemented yet; when it is added, it must filter candidate stops with `ChallengeDef.is_available_for_player_count()` before building the route.
- The jetpack ring race is `scenes/challenges/jetpack_ring_race.tscn`; free flight is `scenes/challenges/free_flight.tscn`, which only holds spawn markers. The lake knock-off is `scenes/challenges/lake_knockoff.tscn`, a 2–4 player last-standing round on a warning-and-drop tile platform at the lower lake. Knock-off tuning lives in `data/lake_knockoff_config.tres`. The challenge opts into water-fall elimination; ordinary player crashes retain their existing checkpoint-respawn behavior.

## Still undecided

- Whether the main menu and lobby are separate scenes or one continuous menu flow.
- Whether the challenge selection UI presents a map, list, cards, or another interface.
- Whether challenge selection requires a host/leader or can be controlled by any player.
- Exact scoring formula and aggregation rules remain open; the required score-screen information is confirmed as round score plus cumulative session total.
- What happens when a controller disconnects during a challenge or between rounds.
- Whether a player can navigate to the main menu through any path that does not request lobby closure.
- Whether a future authored island needs region streaming or chunk loading; do not add it without measured need.
- Whether a later challenge proves the need for a richer shared result type or challenge-specific config Resource; keep the first implementation narrow.

The scene/resource direction and the lifetime/coordinate/result contracts above are the recommended resolution for Issue #9. The first implementation targets the Terrain3D island only. A compact arena is not supported by scene selection alone: current world consumers assume Terrain3D, island bounds, water level, and island spawn behavior. Defer arena implementation until a real challenge needs it and define the smallest explicit world-root contract then. Keep the first result payload challenge-specific; map awarded points into the existing Session API rather than introducing a generic result framework.
