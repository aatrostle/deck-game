# Terrain3D island prototype

_Status: Terrain3D integration is in PR #17. CI has passed the first complete import, collision/player smoke test, platform exports, and Linux runtime launch. Follow-up work now hardens headless addon validation and provides a PR-specific Steam Deck artifact/update path. Actual Steam Deck validation is still required._

Related work: [Issue #14](https://github.com/aatrostle/deck-game/issues/14), [PR #17](https://github.com/aatrostle/deck-game/pull/17).

## Selected terrain system

Terrain3D is the sole terrain renderer/data/collision system for this project. Do not maintain a custom Godot mesh-and-heightmap-collider implementation alongside it. Project-owned code should be limited to source data generation, metadata, repeatable import, and scene/gameplay integration.

Pinned dependency: **Terrain3D v1.1.0-stable** (TokisanGames/Terrain3D, tag v1.1.0-stable). It supports Godot 4.8 and has an MIT license. Include the upstream license and notices with the dependency. There is no required purchase fee or runtime royalty.

Terrain3D is a C++ GDExtension. The dependency therefore includes native binaries and needs explicit packaging for each export platform. Windows and Linux are upstream-supported; macOS has a documented quarantine/signing caveat. Steam Deck remains a required real-device validation, not a claim based on upstream support statements.

## Source heightmap pipeline

The deterministic Python generator from PR #16 remains authoritative:

- heightmap.r16: unsigned 16-bit little-endian, row-major samples.
- metadata.json: dimensions, horizontal world size, vertical range, sea-level convention, seed, and generation parameters.
- PNGs: review-only previews, never authoritative height data.

Terrain3D accepts R16/raw heightmaps. The import process must supply dimensions and the height range/scale because those are not stored in the raw file. Preserve the generator's metadata and derive import settings from it; do not duplicate height decoding or create a second mesh/collision representation in GDScript.

The prototype now has a scripted import path: tools/prepare_terrain3d.sh provisions the pinned addon, then tools/import_terrain.gd configures the upstream importer from metadata and saves the Terrain3D data directory. The first CI attempt reached the upstream importer successfully but failed because the destination directory did not exist; the script now creates it before saving and verifies the first region file. The corrected path still needs a passing CI rerun. Keep generated terrain data out of Git initially unless the resulting resource size and reproducibility review justify committing it. The original starter scene remains at scenes/demo.tscn.

## Steam Deck packaging and validation

Terrain3D's Linux/Vulkan support aligns with the Godot Forward+ project renderer. Upstream's Steam Deck guidance reports successful use but specifically recommends building from source; that guidance references an older Terrain3D/Godot combination. For the first target-device build, prefer a pinned v1.1.0 source build on Linux unless testing establishes that the release binary is suitable.

The CI/export workflow downloads the pinned v1.1.0 release archive for its addon and non-Linux platform binaries, then builds Linux debug/release GDExtension libraries from the matching source tag. It also applies two narrowly scoped compatibility guards to the pinned upstream editor addon: a default display scale when headless editor settings are absent, and a safe export hash when no Terrain3D node is selected. CI must fail on any `SCRIPT ERROR` during editor import, terrain import, or exported Linux runtime launch. A successful export alone does not establish Steam Deck compatibility.

The original demo scene is a fallback for project development, not a second terrain implementation.

## Prototype acceptance

- [ ] Terrain3D v1.1.0-stable is pinned and its MIT license/notices are retained.
- [ ] Generated R16 + metadata import reproducibly into Terrain3D data.
- [ ] Main scene loads Terrain3D and preserves the existing player/controller and elevated demo camera.
- [ ] Original starter demo remains loadable.
- [x] Headless Godot import/smoke test succeeds with the extension available (CI run #127); follow-up CI additionally rejects addon script errors in every import stage.
- [x] Linux export contains the required Terrain3D native library and passes a runtime load check (CI run #127); PR artifact publication and strict log checks are being added.
- [ ] Owner launches the build on Steam Deck, sees the island terrain, and confirms analog-stick movement.
- [ ] Record visual quality, collision, and basic performance observations from the Deck.

Do not claim terrain rendering, controller movement on the island, or Deck performance until the corresponding validation has happened.

## Deferred

Water, vegetation, terrain painting/sculpting workflow, structures, final island dimensions, region partitioning/streaming, four-player terrain performance, and performance budgets remain follow-up work informed by the first playable terrain build.