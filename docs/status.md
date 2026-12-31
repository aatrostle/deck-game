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
- Owner-tested on Steam Deck: Terrain3D island renders, player stands on terrain, analog movement works, and grounding remains stable while moving and jumping.

## In progress

- Visual follow-up to the Terrain3D prototype in PR #17 (Issue #14): terrain texture readability, orbit camera, varied island composition, and initial ocean mesh/material integration.

## Not yet verified

- Visual quality and camera controls after the latest PR #17 follow-up changes.
- Updated CI import, texture loading, smoke tests, and platform exports.
- Ocean coverage, shoreline alignment, and water appearance in the updated Steam Deck build.
- Four-player rendering performance on Steam Deck.