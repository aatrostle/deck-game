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
- Terrain3D v1.1.0-stable selected as the sole terrain system; decision recorded in docs/decisions.md.

## In progress

- Terrain3D island integration prototype (Issue #14, [PR #17](https://github.com/aatrostle/deck-game/pull/17)); replacing the temporary native mesh/collider implementation with Terrain3D.

## Not yet verified

- Terrain3D R16 import and generated data-directory workflow in this project.
- Godot 4.8 parsing/import, Terrain3D smoke test, and Linux/Windows/macOS exports for the integration branch.
- Terrain3D native library packaging and runtime loading in the exported Linux build.
- Terrain rendering, collision, analog-stick movement, and performance on Steam Deck.
- Four-player rendering performance on Steam Deck.