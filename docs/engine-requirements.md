# Engine and platform requirements

Related open work: [input/device assignment (#7)](https://github.com/aatrostle/deck-game/issues/7), [split-screen layouts (#8)](https://github.com/aatrostle/deck-game/issues/8), [world/challenge architecture (#9)](https://github.com/aatrostle/deck-game/issues/9), [weather configuration (#10)](https://github.com/aatrostle/deck-game/issues/10), and [Steam Deck rendering benchmark (#11)](https://github.com/aatrostle/deck-game/issues/11).

_Status: working requirements draft. Confirmed items reflect owner decisions; open items must not be guessed by implementing agents._

## Purpose and scope

Define the engine-level capabilities and technical constraints for deck-game. This document intentionally excludes gameplay mechanics and challenge rules. Prefer Godot's built-in features and ordinary defaults; add custom systems only where the project has a specific requirement.

## Engine and platforms

- Engine: Godot 4.8.
- Language: typed GDScript.
- Primary target: Steam Deck running SteamOS/Linux.
- Secondary target: Windows PC.
- macOS: low-priority future target; preserve the existing export only where it does not complicate primary development.
- Use existing CI/export workflows. Do not change the renderer or platform pipeline without a measured reason and an explicit decision.

## Performance and display

- Target at least 60 FPS on Steam Deck.
- The target includes the demanding case of four local players with independent 3D views.
- Support landscape display resolutions and aspect ratios, including ultrawide displays.
- Portrait orientation is out of scope; split-screen player arrangements do not reorient for portrait displays.
- Steam Deck native display is the primary performance reference.
- Treat 60 FPS as a target that must be validated on real hardware; headless CI cannot prove rendering performance.
- Prefer quality scalability (for example, shadows and effects) over sacrificing the target frame rate.

## Rendering and visual direction

- Full 3D environments, both indoor and outdoor where needed.
- Stylized, simple, low-poly visual direction inspired by the large polygon shapes and repeating textures of Pilotwings 64, modestly modernized.
- Photorealism is not a goal.
- Shadows are desired.
- Reflections and other expensive visual effects may be reduced or omitted if they threaten performance.
- Weather and environment effects must be configurable per challenge (see Environment).
- Renderer selection is not newly decided by this document. The current project configuration uses Forward Plus; benchmark on Steam Deck before changing it.

## Cameras and local multiplayer presentation

- Support 1–4 local players, each with an independent viewport and camera.
- The game supports landscape display orientation only. Portrait orientation is out of scope; do not rotate or reflow the split-screen layouts for portrait displays.
- Layout is determined by the active player count and remains consistent across landscape aspect ratios, including ultrawide displays. Adapt camera framing to the viewport shape rather than changing the player arrangement.
- One player: one full-display viewport.
- Two players: two equal-height horizontal bands, Player 1 on top and Player 2 on the bottom.
- Three players: two equal-height horizontal bands. Player 1 occupies the full width of the top band; Players 2 and 3 share the bottom band side by side in equal-width viewports. All three viewports therefore have equal height.
- Four players: a 2×2 grid of four equal-sized viewports.
- Initial camera scope: third-person follow cameras only, with three selectable zoom levels. Each player can select their zoom independently.
- Future architecture direction: keep camera ownership and configuration independent per player so additional camera modes can be introduced later and different players can eventually use different modes simultaneously. Mixed camera modes are not an initial-release requirement.
- Do not implement fixed, first-person, or other camera modes as part of the initial camera scope.
- Prefer Godot's built-in Camera3D, Viewport/SubViewport, SubViewportContainer and related rendering capabilities. Build only the project-specific orchestration, per-player camera configuration and layout behavior.
- Validate the cost of multiple 3D viewports on Steam Deck early; four-player rendering performance is tracked separately in [issue #11](https://github.com/aatrostle/deck-game/issues/11).

### Godot implementation notes

- A Camera3D renders into its closest parent Viewport; only one camera is active per viewport. Independent SubViewports therefore provide the natural boundary for each player's camera.
- SubViewports can share the root viewport's World3D by default, allowing each player to see the same world through an independent camera.
- Use a SubViewportContainer with stretching enabled (or equivalent explicit viewport sizing) so each viewport follows its assigned layout region.
- For landscape displays, Camera3D's KEEP_HEIGHT aspect mode is the likely default because it preserves vertical framing while allowing horizontal field of view to expand on wider viewports. Confirm framing in-game; do not distort the camera image.
- Godot's SubViewportContainer stretch_shrink can be evaluated later as a resolution/performance scaling option, but it is not an approved quality setting until tested on Steam Deck.

Research references:
- [Godot 4.8: Using Viewports](https://docs.godotengine.org/en/4.8/tutorials/rendering/viewports.html)
- [Godot 4.8: Camera3D](https://docs.godotengine.org/en/4.8/classes/class_camera3d.html)
- [Godot 4.8: SubViewport](https://docs.godotengine.org/en/4.8/classes/class_subviewport.html)
- [Godot 4.8: SubViewportContainer](https://docs.godotengine.org/en/4.8/classes/class_subviewportcontainer.html)

## Input and player assignment

- Support up to four simultaneous local players.
- A player joins by pressing a button on an available controller; joining is immediate and does not require a confirmation prompt.
- The lobby displays four player slots by default, including slots that are not yet occupied.
- Each newly joined controller takes the next player slot in join order: Player 1, Player 2, Player 3, then Player 4.
- Support Steam Deck built-in controls and common external controllers.
- Do not assume controllers are connected by USB only; support operating-system-recognized wired and wireless devices.
- Controller-only input: keyboard and mouse are out of scope.
- Mixed controller configurations are supported; players may use different supported controller types in the same lobby.
- If a controller disconnects, keep its player slot and player identity reserved. When the same controller reconnects, automatically restore that player's control to the existing slot without requiring another button press; it does not create a new player or change join order.
- A disconnected player's slot remains reserved indefinitely; there is no automatic timeout or removal. The lobby remains active even if a player never reconnects.
- A reserved slot cannot be claimed by another controller, and the lobby cannot exceed four assigned player identities even temporarily.
- Players are not individually removed from an active lobby. Explicitly closing the lobby is the only way to end the session and release all player slots.

### Recommended technical direction (research-backed; owner-approved)

- Use one persistent autoload/service (for example, `PlayerInputManager`) as the sole owner of controller discovery, join detection, player-slot assignment, disconnect/reconnect tracking, and device-to-player routing. Gameplay and character scenes consume player-scoped actions; they do not independently discover or claim devices.
- Use Godot's built-in `Input` and `InputMap` for normalized gameplay input. Keep semantic actions (movement, jump, menu navigation, etc.) player-scoped with distinct action names per player (for example, `p1_move`, `p2_move`) and bind each action's joypad events to that player's current Godot device ID via `InputEvent.device`. Do not let every player query the same global action name, because that would combine input from all devices.
- Treat Godot joypad device IDs as temporary runtime addresses, not persistent player identities. Use `Input.joy_connection_changed` for hot-plug notifications and `Input.get_connected_joypads()` to enumerate devices at startup. Route raw `InputEventJoypadButton` / `InputEventJoypadMotion` events using their `device` field; on disconnect, clear the runtime device binding but retain the player slot and stable controller identity.
- For Steam-launched builds, prefer Steam Input **Gamepad Emulation** as the initial input path: Steam translates supported controller types into a standard gamepad-style input stream, allowing Godot's normal InputMap and joypad event handling to remain the gameplay input layer. Avoid adopting Steam's full action-based input API for every gameplay action unless later requirements need its custom action sets or controller-specific glyphs.
- Use the Steamworks Input API through a GodotSteam GDExtension to recover a stable Steam controller handle for an emulated gamepad. Godot 4.8 exposes `Input.get_joy_info(device)`, including `steam_input_index` on Windows/Linux/macOS; Steam's `GetControllerForGamepadIndex` maps an emulated gamepad index to its controller handle. Steam documents `InputHandle_t` as consistently identifying a controller across disconnect/reconnect. Store that handle as the controller identity; when it returns, update the Godot device ID and rebind the original player's actions automatically.
- Configure Steam Input for the controller types the game supports. Steam Input's gamepad-emulation path presents a common gamepad layout, but mappings, duplicated controls, and device enumeration still require testing with the actual controller mix.
- For non-Steam launches or controllers not routed through Steam Input, use Godot's `Input.get_joy_info(device)` serial number when present as a stronger fallback identity. Vendor/product IDs, names, and `Input.get_joy_guid()` describe a device/model or mapping and are not guaranteed to uniquely identify one physical controller. Godot's serial number is optional; therefore automatic same-device restoration cannot be guaranteed for every non-Steam controller. If multiple disconnected controllers are indistinguishable, do not guess and assign the wrong player's slot.
- During lobby join, an unassigned controller's first pressed joypad button claims the next available unreserved slot. Ignore analog motion as a join trigger. A reconnect matching an existing stable identity restores its reserved slot automatically and must not be treated as a new join.

### Validation required before implementation is considered complete

- Steam Deck built-in controls, wired and Bluetooth external controllers, and mixed controller brands/types in one lobby.
- Four simultaneous controllers, including two identical models, to verify identity is not inferred from model/GUID alone.
- Disconnect/reconnect while in the lobby and during a challenge; verify the same player regains control and no other player is affected.
- Reconnect after other devices have connected/disconnected, so Godot device IDs have changed.
- Steam Input enabled and disabled, Steam-launched and non-Steam-launched builds, on SteamOS and Windows.
- Confirm that Steam's emulated gamepad index from Godot maps to the expected Steam controller handle on both SteamOS and Windows.
- Confirm the configured Steam Input mappings expose the expected standard gamepad buttons/axes and that one physical controller cannot drive multiple player slots.

**Owner-approved support boundary:** Steam-launched builds use Steam Input/Gamepad Emulation and the associated Steam controller handle as the supported identity path for automatic same-controller reconnect. For non-Steam launches, restoration is best-effort when a unique serial is available; universal physical-controller identity is not guaranteed. See [the recorded decision](decisions.md#2026-12-29-steam-first-controller-identity-and-reconnect).

**Implemented so far:** per-player actions bound to each controller, join order, reserved slots and reconnect by serial number or model id (never guessed when two match). When two do match, each returned controller presses a button to take back a slot (owner-approved 2026-12-31); presses fill the lowest-numbered slot first, and the screen names that player. The Steam controller handle (GodotSteam) is not implemented yet.

Research references:
- [Godot 4.8 Input](https://docs.godotengine.org/en/4.8/classes/class_input.html) and [InputMap](https://docs.godotengine.org/en/4.8/classes/class_inputmap.html)
- [Godot 4.8 InputEvent](https://docs.godotengine.org/en/4.8/classes/class_inputevent.html)
- [Steam Input Gamepad Emulation best practices](https://partner.steamgames.com/doc/features/steam_controller/steam_input_gamepad_emulation_bestpractices)
- [Steamworks ISteamInput API](https://partner.steamgames.com/doc/api/isteaminput)
- [GodotSteam GDExtension releases](https://github.com/GodotSteam/GodotSteam/releases)

## World and environment

- Initial world: one large, continuous, explorable island.
- The architecture should allow additional distinct worlds later.
- The island contains multiple geographical areas and challenge locations/configurations.
- The intended session flow is lobby creation from the main menu, challenge selection, then loading/starting that challenge and spawning the lobby's players there. Players are not currently expected to explore the island to discover challenges.
- Recommended architecture (Issue #9): represent each authored world as a Godot `PackedScene`. The initial island is one scene containing Terrain3D, ocean, lighting, sky/environment, and authored challenge-location anchors. Compose reusable scenery in the editor; do not split the island into runtime-loaded regions yet.
- Challenge definitions use the existing `ChallengeDef` Resource and reference a world scene, an optional location `NodePath`, a challenge runtime `PackedScene`, and optional environment/effect resources. Keep first-challenge tuning fields in the existing Resource; introduce challenge-specific config Resources only when multiple real challenges demonstrate the need.
- For the first production challenge, target an island-region challenge: instance its runtime scene beneath the configured location anchor. A compact arena is a future option, not an immediately supported interchangeable scene; the current `World`, camera, and player code assume Terrain3D, island bounds, water level, and island spawn behavior. When an arena is actually needed, define a minimal world-root contract (root `Node3D`, explicit spawn transforms, optional ground-height query/collision, and explicit bounds/fall policy) and isolate Terrain3D access behind the island implementation. Do not build a registry or generalized world framework now.
- Lifetime is mode-specific. In party mode, load the selected authored world once for the entire route and keep it resident while challenge runtimes are attached/detached at each stop. Free the world when the party run ends. Individual challenge mode may load/free a world around the selected activity. `Session` and its roster/cumulative totals outlive both. Player instances, viewports/cameras, and HUDs may be reused or recreated, but their input identity must remain stable.
- Do not introduce world streaming, chunk management, or procedural terrain generation as part of challenge architecture. Revisit only after content scale or Steam Deck profiling demonstrates a need.
- Initial environment types: mountains, hills, beaches, coastlines, forests, lakes, rivers, oceans, buildings, roads and paths.
- No caves or underground areas are required.
- Initial environmental presentation is exposed daytime. Nighttime is not currently required.
- Prefer reusable environment components and modular scene composition. Do not introduce complex world streaming unless scale or measured memory/performance needs justify it.

## Lobby and challenge lifecycle

- A local lobby of 1–4 players is established from the main menu before challenge selection.
- Players join the lobby using their assigned input devices; player identity and device assignment persist across rounds.
- The lobby's player presentation is expected to use character-select scenes to render each player's character; exact scene structure and selection behavior remain to be designed.
- Starting an individual challenge loads its world for that activity. Starting party mode loads the authored island once for the whole run; each stop attaches a challenge runtime and removes it before the next stop without reloading the world. Spawn each player from an explicit marker configured by the challenge runtime, converting the marker to a world transform after the runtime is attached.
- Completing a challenge leads to a score screen that displays both the round score and updated cumulative session total for each player, then returns the group to the same persistent lobby.
- Session scores accumulate across multiple challenge rounds. The session/lobby layer retains cumulative results; an individual challenge instance must not own or reset the session total.
- The lobby can select and start another challenge after viewing the score screen; scores continue accumulating across rounds.
- Returning to the main menu requires confirmation to close the lobby. Confirming closure ends the session and resets its scores; cancelling preserves the lobby and totals.
- If any player leaves, disband the entire lobby, end the session, and reset all session scores. Remaining players do not continue with a reduced roster.
- Persistent career records or cross-session leaderboards are not currently required.
- Treat challenge selection/configuration separately from menu UI and challenge runtime lifecycle.
- Independent simultaneous challenges for different players are not currently required.
- Further flow details and unresolved decisions are tracked in [challenge-flow.md](challenge-flow.md).

## Weather and environmental configuration

- Support clear/sunny conditions, cloud cover, fog/atmospheric haze, rain, wind (including vegetation movement), and snow.
- Weather is selected/configured when a challenge loads. Weather does not transition dynamically during gameplay.
- One challenge-wide Godot `Environment` resource is applied to the active world's existing `WorldEnvironment`; if no override is supplied, the world's authored default remains active. Restore the default after each challenge stop. Do not mutate a shared Environment resource in place; duplicate before runtime modification. If an override is configured but the world has no `WorldEnvironment`, report an authoring error.
- Optional weather effects (rain/snow particles, wind-driven vegetation, etc.) are reusable scenes/resources instanced beneath the challenge runtime and freed when that stop ends. Do not build a bespoke weather framework or per-player weather.
- All local players must render the same `World3D` through independent SubViewports. Verify and test that each `SplitScreen.add_view()` SubViewport is explicitly bound to the active world's `World3D`; do not rely on default inheritance as an untested assumption.

## World/runtime contract and validation

- `ChallengeDef.location_path` is resolved from the instantiated world root. Challenge runtime geometry, ring/checkpoint coordinates, and spawn markers are anchor-local. A runtime with no location anchor is attached to the world root and uses root-local coordinates.
- Each player spawn marker is resolved to a global/world transform after the runtime is attached. Do not assume one `World.spawn_point()` is correct for every challenge/player. Terrain height queries, where required by the island implementation, receive world-space positions.
- Challenge-specific results remain challenge-specific. For the jetpack race, report per-player awarded points and the race details needed by its result screen (finish state/time, checkpoint progress, and bash count as applicable). The coordinator converts awarded points to the roster-ordered `Array[int]` expected by the current `Session.record_round()` API. The runtime must not mutate Session or cumulative totals.
- The world remains resident across party route stops; challenge runtime, temporary geometry, weather/effect nodes, and per-stop result data are torn down between stops. The party world is released only when the run ends. Session roster and cumulative totals are never cleared by challenge teardown.
- Headless tests must cover anchor path resolution, local-to-world spawn transforms, runtime attach/detach while preserving world instance identity, environment restoration, and result-to-Session score mapping. Add a split-screen test proving all player SubViewports share the active world's `World3D`.

## Architecture principles for implementing agents

1. Prefer Godot-native features and established project conventions over custom engine abstractions.
2. Keep player/device management, viewport/layout management, world management, and challenge/environment configuration as separable responsibilities.
3. Keep challenge-specific configuration data separate from persistent world content.
4. Make expensive rendering features scalable and profile them on Steam Deck.
5. Do not implement undecided gameplay, first-person behavior, night cycles, dynamic weather transitions, caves, procedural generation, or complex streaming as assumptions.
6. Record costly-to-reverse technical choices in `docs/decisions.md`; update this document when requirements change.
7. Add headless tests for testable logic, but reserve visual quality and performance claims for actual device playtests.

## Open questions (not implementation blockers for the initial documentation)

- Whether fixed cameras are authored as world/area camera points, challenge-owned cameras, or both.
- Whether future island scale or performance will justify runtime region streaming; this is deferred until measured need.
- Which controller types and Steam Input behaviors require explicit testing.
- Initial world scale, terrain authoring approach, and whether/when chunk streaming is needed.
- Exact graphics settings and renderer choice after Steam Deck profiling.
- Save data, player profiles, audio, UI navigation/accessibility, Steam integration and other engine systems have not yet been specified.
