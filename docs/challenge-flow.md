# Lobby and challenge selection flow

_Status: initial architecture requirements. Gameplay and challenge mechanics are out of scope._

## Confirmed player flow

1. Launch the game and arrive at the main menu.
2. Create a local lobby with one to four players.
3. Players join the lobby using their assigned input devices.
4. Select a challenge from the main menu.
5. Load/start the selected challenge.
6. Spawn the participating players into that challenge.

This is the intended initial session model. Players do not need to explore the island to discover or activate challenges.

## Architectural implications

- The local lobby/player roster exists before a challenge is selected.
- Player identity and input-device assignment should remain stable across the transition from menu/lobby into the challenge.
- Challenge selection should identify a challenge definition/configuration, not hardcode a particular scene transition into menu UI.
- A challenge load should provide the selected challenge's world/environment/weather configuration and player spawn configuration.
- The challenge runtime should be able to initialize and cleanly tear down without coupling its lifecycle to menu UI.
- The initial island is a large world containing challenge locations/configurations. Whether each challenge loads the entire island, a relevant region, or a challenge-specific scene is not yet decided.
- Local players participate in the selected challenge as one lobby. There is no current requirement for players to enter separate challenges independently.
- Per-challenge weather is selected at challenge load; dynamic weather transitions are not required.

## Still undecided

- Whether the main menu is a separate scene from the lobby or a single menu flow.
- Whether the challenge selection UI presents a map, list, cards, or another interface.
- Whether challenge selection requires a host/leader or can be controlled by any player.
- Whether the player roster can change after a challenge starts.
- What happens when a controller disconnects during a challenge.
- Whether returning to the menu preserves the current lobby and player assignments.
- Whether challenge definitions are Resources, scenes, data files, or a combination. Prefer Godot-native resources/scenes and decide after inspecting the existing project.
- How the large island is represented at runtime: full world scene, reusable world scene plus challenge configuration, or challenge-specific scenes sharing island assets.

Do not invent answers to these open questions. Implement only the confirmed flow and keep the boundaries flexible.
