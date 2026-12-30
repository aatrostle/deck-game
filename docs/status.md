# Status

_Last updated: 2026-12-30_

## Done

- Starter project: movable, jumping capsule; headless smoke test; CI exports.
- Initial engine/platform requirements documented in `docs/engine-requirements.md`.
- Split-screen layouts and staged per-player camera scope decided and documented (Issue #8).
- High-level game direction recorded in `docs/design.md`.
- Initial lobby, challenge-selection, persistent-session and cumulative-score requirements documented.
- Lobby/session lifecycle documentation merged to `main` (PR #5).
- The merge commit's GitHub Actions build passed.
- Release publishing has run; the latest previously recorded release is Build 33, with Linux, Windows and macOS exports.
- Owner-confirmed Steam Deck baseline: the existing demo build launches, displays the demo scene, and at least one analog stick moves the player.

## In progress

- Deterministic island heightmap generator and review-artifact workflow (Issue #14).
- Terrain has not yet been integrated into the Godot project.

## Not yet verified

- Terrain rendering, collision, and player movement on the island prototype.
- Terrain3D Godot 4.8 Linux export and Steam Deck runtime compatibility.
- Four-player rendering performance on Steam Deck.
