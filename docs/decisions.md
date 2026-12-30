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
