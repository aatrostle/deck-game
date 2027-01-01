# Decisions

## 2026-12-28: Godot, not a custom engine
Existing engine with agent-usable headless tooling; no need yet that it can't meet.

## 2026-12-28: GDScript, not C#
The owner does not hand edit code. GDScript needs no .NET setup in CI and matches most Godot examples.

## 2026-12-28: GitHub Actions builds, releases feed the Deck
Keeps the loop drivable from an iPad with no always-on computer.

## 2026-12-29: Steam-first controller identity and reconnect

Use Steam Input Gamepad Emulation as the normal controller compatibility layer for Steam-launched builds, while keeping Godot's Input/InputMap as the gameplay input layer. A persistent player-input service owns controller discovery, player-slot assignment, device routing, and disconnect/reconnect handling. Use the Steamworks controller handle associated with Godot's Steam Input gamepad index as the stable controller identity on Steam builds; Godot device IDs remain temporary runtime addresses and are rebound when a controller reconnects.

For non-Steam launches, attempt identity restoration using a unique controller serial when the platform exposes one. Do not promise universal reconnect identity outside Steam: serial numbers may be absent, and GUID/vendor/product/name data cannot reliably distinguish two physical controllers of the same model. If identity is ambiguous, do not guess and assign the wrong player's reserved slot.

Rationale: Steam is the expected launch path for almost all play sessions, so using Steam's controller identity provides a practical reliable reconnect path without replacing Godot's normal gameplay input system with Steam action sets. This is a Steam-first support guarantee, not a claim that every non-Steam controller can be uniquely identified.

Implementation validation remains required on SteamOS/Steam Deck and Windows, including mixed controllers, identical models, hot-plug behavior, and Steam Input mapping/index-to-handle behavior. See [engine requirements — input and player assignment](engine-requirements.md#input-and-player-assignment) and [Issue #7](https://github.com/aatrostle/deck-game/issues/7) for the detailed technical direction and validation matrix.

## 2026-12-29: Landscape split-screen layouts and staged camera scope

The game supports landscape orientation only. Split-screen topology is fixed by player count and does not reorient for portrait displays or change for ultrawide landscape displays:

- One player: full display.
- Two players: equal-height top/bottom bands, Player 1 above Player 2.
- Three players: equal-height top/bottom bands; Player 1 spans the top, while Players 2 and 3 share the bottom side by side. All three viewports have equal height.
- Four players: four equal-sized viewports in a 2×2 grid.

Initial camera support is third-person follow only, with three selectable zoom levels per player. Keep camera configuration and ownership independent per player so future camera modes can be added and mixed across players without redesigning the viewport system. Mixed camera modes and additional camera types are future capability, not initial-release scope.

Rationale: predictable player placement and equal viewport heights make the layouts easy to understand and preserve consistent player visibility across supported landscape displays. Independent per-player cameras are compatible with Godot's built-in Camera3D and SubViewport model, while the staged scope avoids implementing camera modes before they are needed. Four-view rendering performance still requires real Steam Deck measurement; see [Issue #11](https://github.com/aatrostle/deck-game/issues/11).

See [engine requirements — cameras and local multiplayer presentation](engine-requirements.md#cameras-and-local-multiplayer-presentation) and [Issue #8](https://github.com/aatrostle/deck-game/issues/8).

## 2026-12-30: Terrain3D is the project's terrain system

Use Terrain3D for terrain rendering, terrain data, collision, LOD and future terrain editing/foliage capabilities. Do not maintain a parallel custom Godot heightfield renderer or collider. Project-owned code should remain limited to deterministic source-heightmap generation, metadata/scale configuration, import automation, and small scene/gameplay integration points.

Pin Terrain3D v1.1.0-stable for the Godot 4.8 project. Terrain3D is MIT-licensed; retain its license and copyright notices. There is no required purchase fee or runtime royalty. Its GDExtension binaries are a platform-specific packaging dependency, not a pure-GDScript addon.

The generator's unsigned 16-bit little-endian R16 output remains the authoritative source. Terrain3D documents R16/raw import and requires dimensions and height range to be supplied separately. Keep the generator metadata as the source of those values.

Steam Deck is the primary runtime target. Upstream documents Linux and Vulkan as supported and reports Steam Deck operation, but its Steam Deck note is based on an older version and recommends building from source. Therefore use a Linux source build for the first Deck-targeted validation unless direct testing proves the release binary works. This is a validation gate, not an assumption of Deck compatibility. Do not add a second terrain implementation as a fallback; if Terrain3D cannot meet the target, revisit the architecture explicitly.

See [terrain prototype](terrain-prototype.md) and [Issue #14](https://github.com/aatrostle/deck-game/issues/14).



## 2026-12-31: A 1 km island built from separate features

The island is about 1 km square (1024 samples at 1 m, four 512 m regions) centred on the world origin, with all collision built at load and no streaming. Approved by the owner so that one island can hold at least 30 challenges. Centring lets the world grow without moving anchors. Headless tests on a cloud machine built full collision in under 1 s at 1 km and over 3 s at 2 km; Steam Deck cost is not yet measured. See [terrain prototype](terrain-prototype.md#island-layout-2026-12-31).
