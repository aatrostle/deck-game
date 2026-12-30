# Status

_Last updated: 2026-12-30_

## Done

- Starter project: movable, jumping capsule; headless smoke test; CI exports.
- Initial engine/platform requirements documented in docs/engine-requirements.md.
- Split-screen layouts and staged per-player camera scope decided and documented (Issue #8).
- High-level game direction recorded in docs/design.md.
- Initial lobby, challenge-selection, persistent-session and cumulative-score requirements documented.
- Lobby/session lifecycle documentation merged to main (PR #5).
- The merge commit's GitHub Actions build passed.
- Release publishing has run; the latest previously recorded release is Build 33, with Linux, Windows and macOS exports.
- Owner-confirmed Steam Deck baseline: the existing demo build launches, displays the demo scene, and at least one analog stick moves the player.
- Deterministic island R16 heightmap generator, metadata, previews, tests, and Actions artifact workflow merged (PR #16).

## In progress

- Godot-native island terrain integration prototype (Issue #14, [PR #17](https://github.com/aatrostle/deck-game/pull/17)); GitHub Actions build #99 is queued.
- Prototype uses the existing player controller and a HeightMapShape3D collision; original demo retained at scenes/demo.tscn.

## Not yet verified

- Godot 4.8 parsing/import, terrain smoke test, and Linux/Windows/macOS exports for the integration branch.
- Terrain visual appearance and player movement on the island in an exported build.
- Steam Deck terrain rendering, analog-stick movement, and performance.
- Terrain3D Godot 4.8 Linux export and Steam Deck runtime compatibility.
- Four-player rendering performance on Steam Deck.
