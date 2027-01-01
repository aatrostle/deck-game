# Gameplay architecture

_Status: conceptual proposal for owner review. This document does not select concrete Godot classes or override the unresolved work in Issues #9 and #27._

The game is moving toward a catalogue of competitive mini-games with multiple ways to access them. The architecture should make it possible to add a challenge without rewriting the lobby, party-mode flow, score screen, or other challenges.

See [gameplay archetype](gameplay-archetype.md) and [party-game reference research](research/party-game-reference-research.md).

## Proposed responsibility boundaries

### 1. Lobby / session

Owns the persistent local group:
- Player roster and player identities.
- Current session state and cumulative session results.
- The selected play experience/mode.
- Returning to the lobby between activities.
- Ending the session and clearing its state.

This builds on the existing confirmed behavior in [challenge-flow.md](challenge-flow.md): one-to-four players join, the roster persists between rounds, cumulative scores are retained, and leaving disbands the lobby.

### 2. Mode coordinator

Owns the rules for how a set of activities is selected and sequenced:
- **Party mode:** use the existing island/world and generate a session-specific route through its authored mini-game locations; coordinate progression along that route; collect each challenge result; update cumulative party standings; and decide when the party session ends. Do not generate new terrain as part of party setup.
- **Individual challenge:** launch one selected mini-game, present its result, and offer an appropriate retry/return path.
- **Casual lobby:** exact behavior is open; should reuse session/player state rather than invent a separate player-lifecycle system.

The coordinator should not implement the internal mechanics of a mini-game. It should deal in challenge identifiers/configuration and standardized results.

### 3. Challenge definition

A challenge definition describes what can be selected and what the runtime needs to start it. Candidate metadata:
- Stable identifier and player-count range.
- Display name/description and control instructions.
- Mechanic/topology tags (for catalogue filtering and party variety).
- Runtime scene or implementation reference.
- Arena/world requirements and player spawn configuration.
- Round duration or completion policy.
- Scoring/result policy.
- Optional environment/audio presentation configuration.

This is a candidate data contract, not an approved schema. Godot Resources, scenes, or a combination remain open under [Issue #9](https://github.com/aatrostle/deck-game/issues/9).

### 4. Challenge runtime

A running challenge owns only its local round:
- Initialize its arena/stage and participating players.
- Run its own objective, hazards, timer, and rules.
- Determine per-player outcomes and any team outcomes.
- Signal completion/failure and emit a structured result.
- Clean up its runtime state when the round ends.

It should not own the lobby roster or cumulative session score. A challenge should not need to know whether it was launched from party mode or individual challenge mode.

### 5. Results and scoring

Separate **round outcome** from **session standings**:
- The challenge reports a result for each participant (for example placement, score, completion state, or elimination state as applicable).
- The mode coordinator interprets that result according to the active mode.
- Party mode uses straightforward cumulative point accumulation across regular challenges and the final boss. Ties are allowed; no tie-breaker or more elaborate scoring system is currently specified.
- The final boss uses the normal challenge result contract: its configured completion condition determines whether the party beat the world, and its challenge score is added to cumulative standings.
- Individual challenge mode may display a standalone score or best result.
- The session retains any cumulative values that the owner decides should persist in the lobby.

Do not bake one universal scoring formula into the challenge base. Different mini-games may naturally produce time, points, placement, survival duration, or objective progress. The common result should preserve enough information for a mode to interpret it.

### 6. Presentation and transitions

Use a consistent outer flow for:
1. For party mode, present the island route and transition to the next challenge location (map reorientation, player-marker travel animation, camera zoom).
2. Activity introduction / instructions.
3. Short ready/countdown phase.
4. Active play.
5. Results.
6. For party mode, pull back to the island presentation and transition to the next route location; otherwise retry or return to the lobby.

This is a proposed player-experience pattern. Not every challenge needs a separate bespoke scene for every phase; shared presentation can reduce repeated work.

## Lifecycle sketch

```text
Lobby / Session
    |
    +-- choose play experience
            |
            +-- Party Mode Coordinator
            |       |
            |       +-- generate shared random route
            |       +-- for each required route stop: transition -> run challenge -> result
            |       +-- update party standings
            |       +-- run world-specific final boss challenge -> result
            |       +-- add boss points -> final standings
            |       +-- world beaten only if boss passed
            |
            +-- Individual Challenge
            |       |
            |       +-- select one challenge -> run -> result
            |       +-- retry or return
            |
            +-- Casual Lobby
                    |
                    +-- behavior and entry/exit contract TBD
```

The mode coordinator hands off to a challenge runtime and receives a result. It does not reach inside challenge-specific nodes to drive their mechanics.

## Party overworld and challenge arenas

The owner has clarified that party mode should use the **existing, authored island/world**, not generate a new overworld or terrain for each session. The island is expected to contain a large catalogue of mini-game locations; roughly 100 was offered as an illustrative scale, not a committed content count.

At each party-mode start, party setup procedurally generates a **session-specific route through the existing challenge locations**. That route selects the mini-games and their progression for the run. Players accumulate points across the selected games toward an overall winner.

This establishes a responsibility above individual challenge runtimes: party setup/route generation must produce a valid route through the authored catalogue, subject to constraints such as variety, availability, and player-count compatibility once those rules are defined. The party coordinator advances the session along that route and aggregates challenge results. Keep route generation and travel/progression rules separate from the mechanics of any one mini-game.

The owner has clarified that travel between mini-games is primarily a **presentation transition**, not continuous open-world traversal. The intended visual sequence is: show the island map, rotate/reorient it toward the next destination, animate player icons jogging across the terrain along the generated route, then zoom the camera into the next mini-game location. After the challenge and results, the presentation can pull back to the island and repeat for the next stop.

Architecturally, this suggests keeping route data separate from a map-presentation/transition layer. The route generator decides which authored locations are visited and their order (or branching options); the presentation layer visualizes movement between them and transitions into the selected challenge. Player icons moving across the map need not be the actual player-controlled gameplay characters, and should not imply that continuous island navigation is required.

The route is generated once for the whole party at the start of the run. Players do not choose among branches during the run: the generated itinerary is shared, and the group completes every regular challenge on that route in sequence. The random selection/order creates replayability and anticipation. Each generated route visits a configurable subset of the catalogue, not every location by default. The number of regular challenge stops is intentionally configurable rather than fixed; party progression requires completing every stop selected for that route.

The party route culminates in a **world-specific final boss challenge**. Each world defines its own boss as a normal configured challenge, with its own scene, controls, rules/objectives, completion condition, and scoring. It uses the regular challenge lifecycle and result contract rather than requiring a separate boss gameplay framework. Its special role is that it is the final challenge in that world's party-mode run: the party must satisfy its completion condition to beat the world, and the points it awards contribute to the same cumulative standings as all other challenges. Boss-specific mechanics and scoring belong to that challenge's definition. The procedural system should select and connect existing locations; it should not be treated as a terrain generator.

The island is therefore the shared world and authored content container. Some challenge locations may still hand off to compact purpose-built arenas or reusable arena templates if their mechanics require it, but those activities are selected as part of the route rather than requiring a newly generated overworld. Activities that do not need the 3D island remain possible, but should be justified by their design.

Do not force every activity into the island solely because it exists. Conversely, do not introduce a separate scene/world for every challenge without evidence. Decide per challenge based on camera, player interaction, spatial footprint, asset reuse, and loading cost. This needs to be reconciled with Issue #9 before implementation.

## Practical implementation direction (proposal)

- Keep one stable session/player owner above all modes.
- Treat party mode and individual challenge as different orchestration paths over the same challenge catalogue and runtime contract.
- Keep challenge-specific rules inside the challenge, not in menu/lobby scripts.
- Define a small result contract that can represent different win conditions without imposing a single scoring system.
- Prefer simple Godot-native Resources/scenes after inspecting the existing implementation; avoid a generic minigame framework until two or three real challenges demonstrate what must be shared.
- Keep challenge metadata and mechanics separate enough that party mode can choose a varied sequence without hardcoding challenge scene paths in UI.
- Add headless tests for mode progression, result aggregation, cancellation/return paths, and challenge lifecycle once the rules are agreed.

## Decisions still required

- Confirm what the three play experiences mean to the owner, especially casual lobby versus individual challenge.
- Define route-generation constraints and how configurable route length is exposed. The current direction is a shared random route through a configurable subset of the catalogue; every selected regular challenge is mandatory, followed by that world's configured final boss challenge. The boss uses the same challenge lifecycle and scoring/result contract as other challenges; its completion condition gates world completion, and its points contribute to the same cumulative standings. Simple cumulative points are used and ties are allowed.
- Agree what counts as a challenge and what result data every challenge must return.
- Decide whether a challenge can involve teams, uneven teams, solo play, or CPU opponents.
- Decide which activities live in the party overworld versus separate arenas, and how the overworld hands off to them.
- Resolve challenge definition/runtime/world ownership in Issue #9.
- Define the remaining numerical scoring and tuning details for the first challenge in [Issue #27](https://github.com/aatrostle/deck-game/issues/27).
- Decide how failure, elimination, disconnect, tie, and player drop-out work per mode.

No architecture decision is final until these questions are reviewed with the owner and the relevant issues are resolved.
