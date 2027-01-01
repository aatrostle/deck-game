# Terrain3D island prototype

_Status: The square, grass-textured surface around the island was caused by terrain settings and is fixed in PR #17. The owner verified the fix on Steam Deck on 2026-12-31. Camera work is in [Issue #18](https://github.com/aatrostle/deck-game/issues/18)._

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

The prototype now has a scripted import path: tools/prepare_terrain3d.sh provisions the pinned addon, then tools/import_terrain.gd configures the upstream importer from metadata and saves the Terrain3D data directory. Keep generated terrain data out of Git initially unless the resulting resource size and reproducibility review justify committing it. The original starter scene was removed when the game got its menu and lobby (2026-12-31).

## Visual prototype iteration

The first Deck build showed Terrain3D's gray/hatched placeholder material. The scene had explicitly enabled `show_checkered`, and Terrain3D 1.1.0 also uses its checker pattern when the texture list is empty. The scene now references a small project-owned grass texture asset through `Terrain3DAssets`; the headless smoke test checks that at least one Terrain3D texture asset is loaded.

The island layout is described below. The output remains deterministic R16 data and the existing Terrain3D importer remains authoritative for rendering and collision.

The single orbit camera of the prototype has been replaced by one follow camera per player; current controls are in the [README](../README.md#controls).

**Ocean water is part of the main scene.** Terrain3D v1.1.0 provides a separate ocean clipmap mesh; the scene assigns Terrain3D's clipmap-compatible ocean `ShaderMaterial` through a project-owned resource. The shader is tuned for calm blue water and depth-based shoreline fading. The generated metadata defines sea level at normalized `0.20`; the importer maps that to world Y = 0 m, matching the Terrain3D node origin and ocean surface. The heightfield continues to 10 m below sea level outside the island, so the ocean covers submerged terrain.

### Keeping terrain out of the ocean

Two terrain settings once put grass-textured ground at sea level, on top of the water:

- A 257-sample heightmap was one sample wider than a 256 region, so the import made extra, almost entirely flat regions. The heightmap must be an exact number of regions wide, and the importer fails otherwise.
- Terrain3D's default flat world background drew ground at 0 m beyond the regions. The terrain material now sets `world_background` to None.

`shore_blend` is 1.0 so that water over the 10 m deep sea floor is opaque and the edge of the terrain stays hidden.

The initial water is intentionally calm; waves, reflections, refraction, shoreline foam, buoyancy, lakes, and rivers are later refinements.

## Island layout (2026-12-31)

About 1 km square: 1024 x 1024 samples at 1 m spacing over four 512 m regions, centred on the world origin so that later growth does not move anchors. Heights span 96 m. The owner wants room for at least 30 challenges, which may overlap and turn on and off.

The generator builds a plain base and then separate features (hills, water, flat-topped rock, race walls), each with a limited reach, so editing one leaves other ground unchanged. It also writes `color.png`, imported as the Terrain3D colour map (seabed, sand, grass, rock, peak); the ground texture is neutral grey detail. Only the ring race area is designed in detail; other areas are rough shapes.

The race route is written both in the generator (`ROUTE`) and in the race scene. Change them together.

All collision is built at load, because players spread out and dynamic collision follows one point. Terrain detail also follows one point; whether distant players see a difference is not yet checked on hardware.

## Steam Deck packaging and validation

Terrain3D's Linux/Vulkan support aligns with the Godot Forward+ project renderer. The CI/export workflow provisions the pinned v1.1.0 addon and builds Linux debug/release GDExtension libraries from the matching source tag. CI must fail on any `SCRIPT ERROR` during editor import, terrain import, or exported Linux runtime launch. A successful export alone does not establish Steam Deck compatibility.


## Visual iteration validation

- [x] Remove the explicitly enabled checkerboard debug display.
- [x] Add a project-owned Terrain3D texture asset and assert it loads in the smoke test.
- [x] Add right-stick orbit and L2/R2 zoom controls without changing player movement/jump mappings.
- [x] Replace the single dominant summit with multiple peaks, branching ridges, rolling hills, and a basin in the deterministic generator.
- [x] Enable Terrain3D ocean clipmap, align it to generated sea level at world Y = 0, and keep surrounding terrain below sea level.
- [x] Use Terrain3D's clipmap-compatible ocean shader for calm blue water and depth-based shoreline fading.
- [x] Keep terrain out of the ocean: one region, no world background.
- [x] Owner confirms water coverage and shoreline on Steam Deck.
- [ ] Camera framing and follow behavior are handled separately in [Issue #18](https://github.com/aatrostle/deck-game/issues/18).

## Prototype acceptance

- [ ] Terrain3D v1.1.0-stable is pinned and its MIT license/notices are retained.
- [ ] Generated R16 + metadata import reproducibly into Terrain3D data.
- [ ] Main scene loads Terrain3D and preserves the existing player/controller.
- [x] Original starter demo remains loadable.
- [x] Headless Godot import/smoke test succeeds with the extension available; later CI also rejects addon script errors in import/export stages.
- [x] Linux export contains the required Terrain3D native library and passes a runtime load check.
- [ ] Owner confirms final water coverage and shoreline on Steam Deck.

Do not claim terrain rendering, controller movement on the island, or Deck performance until the corresponding validation has happened.

## Deferred

Water waves/reflections/shoreline effects, buoyancy, lakes/rivers, vegetation, terrain painting/sculpting workflow, structures, region streaming, four-player terrain performance, and performance budgets remain follow-up work informed by the first playable terrain build.

## Handoff: making the island natural (2026-12-31)

Work continues on [PR #41](https://github.com/aatrostle/deck-game/pull/41) (branch `feature/island-1km`, not merged), tracked in [Issue #40](https://github.com/aatrostle/deck-game/issues/40).

**Owner feedback:** the course and generation are great examples of the challenges wanted, but transitions are not natural: nearly sheer hills, large flat spaces, then sudden drop-offs. The owner may make a reference to work from.

**Likely causes in `tools/island_terrain/generate.py` (from reading the code, not yet tested):**
- Most land is a 3.5 m base with about 2 m of variation, so it reads as flat.
- Race walls rise 13-21 m over about 6 m; mesas rise up to about 30 m over 10-14 m (`WALLS`, `MESAS`).
- Features are separate shapes with no foothills joining them.

**Ideas to try (proposals):** broad elevation from coast to interior; several scales of noise; foothills and wider slopes; a slope limit or erosion pass, with cliffs only where chosen; ridges that grow out of hills in place of straight walls. Boulders and trees after the land shape works.

**Keep:** deterministic output, features with limited reach, `ROUTE` matching the race scene, the climbing and pilot checks in `tests/challenge_test.gd`. Gentler slopes widen features, so re-check ring clearance.

**Useful reference from the owner:** photos or game screenshots of terrain he likes (with what he likes about each), a hand-drawn map, or a grayscale height image.

**Still unchecked:** water under the Deck's renderer, frame rate, load time, human clean time. Local screenshots used software OpenGL and are no evidence for water.

**Local testing:** Godot 4.8 from GitHub releases; `BUILD_LINUX_FROM_SOURCE=0 bash tools/prepare_terrain3d.sh`, then the generate, import and test steps in `.github/workflows/build.yml`. Do not commit the generated `.uid` files.
