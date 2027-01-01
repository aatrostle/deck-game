# Gameplay architecture

_Status: architecture recommendation derived from the current Godot implementation and requirements. Issue #9 records the owner review and remaining implementation details._

The game is moving toward a catalogue of competitive mini-games with multiple ways to access them. The architecture should make it possible to add a challenge without rewriting the lobby, party-mode flow, score screen, or other challenges.

See [gameplay archetype](gameplay-archetype.md), [party-game reference research](research/party-game-reference-research.md), [lobby and challenge flow](challenge-flow.md), and [Issue #9](https://github.com/aatrostle/deck-game/issues/9).

## World and challenge architecture (Issue #9)

### World scenes

- Treat a world as an authored Godot `PackedScene`. The initial island is one continuous world scene containing its Terrain3D terrain, ocean, lighting, sky/environment, and authored challenge-location anchors. Reusable scenery can be composed into that scene in the editor; do not split the island into runtime-loaded regions yet.
- Keep challenge locations as lightweight `Node3D` anchors in the world scene. `ChallengeDef.location_path` resolves from the instantiated world root (not from the runtime or current scene). The runtime scene is instanced beneath that anchor. The anchor is a placement point and lifecycle boundary, not a second world or a gameplay framework.
- **Coordinate rule:** challenge-authored geometry, ring/checkpoint positions, and spawn markers inside the runtime scene are anchor-local. Do not mix world-space X/Z values with anchor-local child transforms. When a spawn marker is used, transform its global transform after the runtime is attached to the world; pass that world transform to the player. Query terrain/ground using the resulting world-space position. An empty `location_path` means the runtime is attached to the world root and its coordinates are world-root-local.
- **Party mode:** load the selected world once when the party run starts and keep that same world instance resident through every route stop, challenge, result screen, and island-map transition. Replace the active challenge runtime between stops; do not reload the island for each mini-game. Free the world when the party run ends and the group returns to the lobby.
- **Individual challenge mode:** may use a shorter world lifetime: load the selected world for the activity and release it when the activity/result flow ends. Do not force individual mode to retain a world across unrelated selections.
- The lobby `Session` is longer-lived than either mode and continues to own the roster and cumulative session totals until the lobby is closed/disbanded. World lifetime, challenge lifetime, and lobby-session lifetime are separate scopes.
- Additional worlds are additional authored scenes. Do not introduce a world registry, region streaming, terrain chunk manager, or procedural terrain system until content scale or measured Steam Deck memory/performance demonstrates a need.

### Challenge definitions and runtime scenes

- Keep the existing `ChallengeDef extends Resource` as the catalogue/configuration object. Extend it only with fields needed to select the world scene, optional location `NodePath`, challenge runtime `PackedScene`, and optional challenge `Environment` / effect scene. Keep display metadata and first-challenge tuning data in the resource for now.
- A challenge runtime is an ordinary authored scene with a script on its root. It owns that stop's rules, timers, checkpoints, hazards, temporary geometry/effects, and completion signal. It receives the instantiated world and participating player instances through a small `setup(...)` call; it does not create or own the lobby/session or the party route.
- The mode/round coordinator owns player spawning and the transition into/out of the runtime. Each challenge runtime exposes its own spawn markers (or an explicitly documented per-player spawn mapping); do not rely on one generic `World.spawn_point()` for all participants. Resolve each marker to a world transform after attaching the runtime. Challenge teardown removes its runtime subtree and all challenge-scoped effects while leaving the party world intact.
- Do not create an abstract `MiniGame` base class, plugin registry, generic component system, or universal result framework now. Preserve the existing `Course` logic as the first runtime while moving its construction behind a scene reference. Let a second or third real challenge demonstrate which runtime methods/result fields genuinely need to be shared.
- **First-result boundary:** the jetpack runtime should emit a narrowly typed, challenge-specific result for each player (at minimum player identity/slot, awarded points, finish/completion state, elapsed time when applicable, checkpoint progress, and bash count if used for scoring/feedback). The mode coordinator interprets that result and passes only the points to the existing `Session.record_round(Array[int])` boundary in roster order. Do not make the runtime mutate `Session` or invent a universal result schema for future challenges. Keep richer per-round details available to the result presentation without treating them as cumulative session state.
- For the jetpack ring race, `ring_course.tres` remains its `ChallengeDef`; its runtime scene owns ordered rings, per-player checkpoint progress, crash respawn selection, boost/bash behavior, and race completion. Proposed tuning values remain provisional. The definition points to the island world and a named course location; it does not claim the entire island as the course.

### Region challenges and future compact arenas

- **First implementation target:** island-region challenges only. Select the island as `world_scene`, set `location_path` to the authored course anchor, then instance the challenge runtime beneath it. Runtime geometry, rings/checkpoints, and spawn markers are local to that anchor.
- A compact arena is a valid future content direction, but it is **not supported merely by changing `world_scene`** today. The current `World` script and its consumers are coupled to Terrain3D (`world.terrain`, `world.height_at()`, island spawn behavior, and hard-coded island bounds/water policy). Do not claim that an arbitrary arena scene works until those assumptions are removed or explicitly provided by the arena.
- When a real compact-arena challenge is scheduled, define the smallest required world-root contract from its actual needs: a root `Node3D`, explicit player spawn transforms, optional ground-height query/collision behavior, and explicit bounds/water/fall policy. Keep Terrain3D-specific access behind the island implementation. Do not build a generalized world plugin/registry now.
- The optional location anchor remains a placement mechanism; it is not itself a promise that every world type is interchangeable.

### Environment and weather

- A challenge selects one Godot `Environment` resource through its definition. The coordinator resolves the `WorldEnvironment` on the instantiated world root (the current island scene has a child named `Environment`) and assigns the override there; if omitted, the world's authored default remains active. If the selected world has no `WorldEnvironment`, an override is an authoring/configuration error to report clearly, not a reason to silently create a second environment system.
- Treat an assigned `Environment` as shared authored configuration: do not mutate the resource in place at runtime. If runtime-specific changes are ever required, duplicate the resource before modifying it. Restore the world's authored default when a challenge override is cleared and before the next challenge starts.
- Optional weather effects (rain/snow particles, wind-driven vegetation or similar) are reusable scenes/resources referenced by the definition and instanced under a challenge-owned node. They are challenge-scoped and are removed when that runtime is torn down; the world itself remains resident for the party run.
- One challenge-wide environment is active for all local players because their SubViewports must render the same `World3D`. Do not attempt per-player weather or dynamic transitions. Verify explicitly that each split-screen SubViewport uses the same world instance; do not rely on implicit viewport inheritance without a test.

### Ownership and cleanup by lifetime

- **Lobby/session lifetime:** `Session` owns the player roster, stable player identities/controller assignments, and cumulative session totals. It survives individual challenges and party runs until the lobby is explicitly closed or disbanded.
- **Party-run lifetime:** the party-mode coordinator owns the generated route and the selected world instance. The world (including Terrain3D, ocean, authored locations, and default environment) is loaded once at run start and freed only when the party run ends. The party route and standings survive each challenge transition.
- **Challenge-stop lifetime:** one challenge runtime, its temporary geometry/hazards/checkpoints, challenge-specific environment override/effect instances, and per-stop result data exist for one route stop. Tear these down before starting the next runtime; do not free/reload the party world.
- **Presentation/player lifetime:** the coordinator owns player character instances, split-screen viewports/cameras, and HUDs. They may be reused across challenge stops when safe; if recreated, preserve player identity and input routing from `Session`. The implementation must not accidentally bind a viewport to a freed or different `World3D`.
- On completion, the runtime emits its challenge-specific per-player results. The mode coordinator interprets them, updates standings/session totals through the existing session boundary, and presents round plus cumulative values. Returning to the lobby ends the party run and releases its world; it does not reset `Session`.
- Closing/disbanding the lobby resets `Session`; ending a challenge stop or party run does not.

This is a deliberately small first implementation contract, not a commitment to world streaming or a generalized mini-game framework.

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

The coordinator should not implement the internal mechanics of a mini-game. It should deal in challenge identifiers/configuration and challenge-owned result payloads, translating only the information needed for mode standings/session totals. Do not require every challenge to emit the same detailed result shape.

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

For the first implementation, use the existing `ChallengeDef` Resource for catalogue metadata/configuration and a `PackedScene` for the runtime. The concrete fields and world/location behavior are defined in the World and challenge architecture section above.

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
- Each challenge reports a result for every participant using the narrowest shape that supports that challenge's presentation and mode rules. The jetpack race result includes points plus its relevant race outcome/progress fields; other challenges may report different details.
- The mode coordinator interprets each result according to the active mode and converts awarded points into the roster-ordered integer array expected by the existing `Session.record_round(Array[int])` API. The challenge runtime never writes cumulative totals directly.
- Party mode uses straightforward cumulative point accumulation across regular challenges and the final boss. Ties are allowed; no tie-breaker or more elaborate scoring system is currently specified.
- The final boss uses the normal challenge result contract: its configured completion condition determines whether the party beat the world, and its challenge score is added to cumulative standings.
- Individual challenge mode may display a standalone score or best result.
- `Session` retains cumulative lobby totals across rounds and party runs until lobby closure/disband. A party-run route/standings object may have a shorter lifetime, but must not reset the lobby's cumulative totals.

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
            |       +-- load one authored world for the entire run
            |       +-- for each required route stop: transition -> attach runtime -> run -> result -> detach runtime
            |       +-- keep the same world resident between stops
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

The island is therefore the shared authored world and content container for the party run. It remains loaded while challenge runtimes are swapped at the selected anchors. A future challenge may use a compact arena, but that requires the minimal world-root contract and removal of current Terrain3D/island assumptions described above; it is not part of the first jetpack implementation.

## Practical implementation direction (proposal)

- Keep one stable session/player owner above all modes.
- Treat party mode and individual challenge as different orchestration paths over the same challenge catalogue and runtime contract. Party mode retains its world for the whole route; individual mode may release it after its activity.
- Keep challenge-specific rules inside the challenge, not in menu/lobby scripts.
- Define a small result contract that can represent different win conditions without imposing a single scoring system.
- Use the existing `ChallengeDef` Resource plus ordinary `PackedScene` world/runtime scenes; avoid a generic mini-game framework until two or three real challenges demonstrate what must be shared.
- Keep challenge metadata and mechanics separate enough that party mode can choose a varied sequence without hardcoding challenge scene paths in UI.
- Add headless tests for mode progression, result aggregation, cancellation/return paths, and challenge lifecycle once the rules are agreed.

## Decisions still required

- Confirm what the three play experiences mean to the owner, especially casual lobby versus individual challenge.
- Define route-generation constraints and how configurable route length is exposed. The current direction is a shared random route through a configurable subset of the catalogue; every selected regular challenge is mandatory, followed by that world's configured final boss challenge. The boss uses the same challenge lifecycle and scoring/result contract as other challenges; its completion condition gates world completion, and its points contribute to the same cumulative standings. Simple cumulative points are used and ties are allowed.
- Agree what counts as a challenge and what result data every challenge must return.
- Decide whether a challenge can involve teams, uneven teams, solo play, or CPU opponents.
- Decide which activities live in the party overworld versus separate arenas, and how the overworld hands off to them.
- Confirm the recommended scene/resource contract and any owner-specific exception in [Issue #9](https://github.com/aatrostle/deck-game/issues/9).
- Define the remaining numerical scoring and tuning details for the first challenge in [Issue #27](https://github.com/aatrostle/deck-game/issues/27).
- Decide how failure, elimination, disconnect, tie, and player drop-out work per mode.

These are product/gameplay questions that remain open; they do not block the narrow island/jetpack architecture in Issue #28. The implementation contract above is a recommendation grounded in the current code and confirmed party/lobby lifetime requirements. Do not expand #28 into compact-arena support, world streaming, or a generalized result framework.
