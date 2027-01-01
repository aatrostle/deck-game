# Lobby and challenge selection flow

Related open discovery: [player input and device assignment (#7)](https://github.com/aatrostle/deck-game/issues/7) and [island/challenge lifecycle (#9)](https://github.com/aatrostle/deck-game/issues/9).

_Status: confirmed flow, first placeholder version built. See [roadmap #30](https://github.com/aatrostle/deck-game/issues/30). Challenge rules are defined through [#27](https://github.com/aatrostle/deck-game/issues/27)._

## Confirmed session flow

1. Launch the game and arrive at the main menu.
2. Create a local lobby with one to four players.
3. Players join the lobby using their assigned input devices. Player assignment follows join order.
4. Select a challenge from the lobby/main-menu flow.
5. Load the main island world, enable and configure the selected challenge, and spawn the lobby's players at the challenge's configured starting locations.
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
- Starting a challenge loads the main island world, enables/configures the selected challenge, then spawns the lobby's players at the spawn locations configured for that challenge.
- Challenge enablement/configuration should own or expose the information needed to activate its area, apply its environment/weather settings, and select player spawn locations. The exact data model and activation mechanism are implementation decisions.
- The challenge runtime should be able to initialize and cleanly tear down without coupling its lifecycle to menu UI.
- After the score screen, return to the persistent lobby/session state rather than rebuilding the lobby or resetting cumulative scores.
- Returning to the main menu is a lobby-closing action that requires explicit confirmation. Confirming closure ends the session and resets its scores; cancelling leaves the lobby/session intact.
- Any player leaving disbands the entire lobby, ends the session, and resets its scores. The implementation does not support a reduced lobby continuing after one participant leaves.
- Local players participate in the selected challenge as one lobby. There is no current requirement for players to enter separate challenges independently.
- Per-challenge weather is selected at challenge load; dynamic weather transitions are not required.

## Current placeholder choices

Made by the implementing agent so the loop could be played. They are not owner decisions and are cheap to change.

- The menu and lobby are one continuous flow drawn by `scripts/game.gd`.
- Any joined player can choose the challenge, pause, or close the lobby.
- A challenge is a `ChallengeDef` resource in `data/`; the island is loaded for each round and freed afterwards ([#9](https://github.com/aatrostle/deck-game/issues/9)).
- A controller disconnecting during play pauses the game.
- With identical controllers, slots are reclaimed in player-number order.
- Ring course: 8 rings, 120 s limit. A finish scores 1000 minus 5 per second (at least 100); otherwise 10 per ring.
- A crash returns the player to their start. Ring progress is kept and the clock keeps running.

## Still undecided

- Whether the main menu and lobby are separate scenes or one continuous menu flow.
- Whether the challenge selection UI presents a map, list, cards, or another interface.
- Whether challenge selection requires a host/leader or can be controlled by any player.
- Exact scoring formula and aggregation rules remain open; the required score-screen information is confirmed as round score plus cumulative session total.
- What happens when a controller disconnects during a challenge or between rounds.
- Whether a player can navigate to the main menu through any path that does not request lobby closure.
- Whether challenge definitions are Resources, scenes, data files, or a combination. Prefer Godot-native resources/scenes and decide after inspecting the existing project.
- How challenge enablement activates/configures its area and associated systems within the main island world.
- How the island world is represented internally and whether parts of it need to be unloaded when a challenge ends.

Do not invent answers to these open questions. Implement only the confirmed flow and keep the boundaries flexible.
