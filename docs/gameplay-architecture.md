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
- **Party mode:** generate a procedural overworld for the new party session; populate it with a sequence of randomly selected mini-games; coordinate progression through that sequence; collect each challenge result; update cumulative party standings; and decide when the party session ends. The precise map navigation and progression rules remain open.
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
- Party mode may aggregate results across several challenges.
- Individual challenge mode may display a standalone score or best result.
- The session retains any cumulative values that the owner decides should persist in the lobby.

Do not bake one universal scoring formula into the challenge base. Different mini-games may naturally produce time, points, placement, survival duration, or objective progress. The common result should preserve enough information for a mode to interpret it.

### 6. Presentation and transitions

Use a consistent outer flow for:
1. Activity introduction / instructions.
2. Short ready/countdown phase.
3. Active play.
4. Results.
5. Mode-specific next step (next party round, retry, or return to lobby).

This is a proposed player-experience pattern. Not every challenge needs a separate bespoke scene for every phase; shared presentation can reduce repeated work.

## Lifecycle sketch

```text
Lobby / Session
    |
    +-- choose play experience
            |
            +-- Party Mode Coordinator
            |       |
            |       +-- select challenge A -> run -> result
            |       +-- select challenge B -> run -> result
            |       +-- update party standings -> final standings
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

The owner has confirmed that each new party-mode start should generate a procedural overworld map for that playthrough. It contains a sequence of randomly selected mini-games, with results contributing to cumulative points and an overall winner. The procedural map is intended to make each party run feel dynamic and replayable.

This establishes a new responsibility above individual challenge runtimes: party setup/map generation must produce a session-specific ordered (or otherwise navigable) set of challenge opportunities. The party coordinator then advances the session through that map and aggregates challenge results. Keep map generation and traversal rules separate from the mechanics of any one mini-game.

The exact map representation and player interaction are unresolved. A sequence could be represented as a linear route, branching route, or another structure; do not choose one yet. It is also not yet decided whether players move an avatar around the map, select destinations through UI, or transition automatically.

The existing project direction has one large island with challenge locations, and the current placeholder loop loads the island and activates a selected challenge. The new catalogue may include:
- Activities embedded in the generated party overworld.
- Compact purpose-built arenas.
- Reusable arena templates with different rules.
- Activities that do not need the 3D island at all.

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
- Define party-mode overworld topology, navigation/progression, sequence generation, tournament length, and scoring.
- Agree what counts as a challenge and what result data every challenge must return.
- Decide whether a challenge can involve teams, uneven teams, solo play, or CPU opponents.
- Decide which activities live in the party overworld versus separate arenas, and how the overworld hands off to them.
- Resolve challenge definition/runtime/world ownership in Issue #9.
- Update the existing ring-course placeholder: retain it as a first challenge, redesign it, or replace it.
- Decide how failure, elimination, disconnect, tie, and player drop-out work per mode.

No architecture decision is final until these questions are reviewed with the owner and the relevant issues are resolved.
