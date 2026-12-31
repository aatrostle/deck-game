# Terrain3D island prototype

_Status: The owner tested build 162 on Steam Deck. Island, player, and ocean render; the ocean appearance is visibly incorrect and shoreline needs refinement. PR #17 now replaces the prototype StandardMaterial with Terrain3D's clipmap-aware ocean shader, tuned for calm blue water and a softer depth-based shoreline. Camera framing is tracked separately in [Issue #18](https://github.com/aatrostle/deck-game/issues/18)._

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

## Visual prototype iteration

The first Deck build showed Terrain3D's gray/hatched placeholder material. The scene had explicitly enabled `show_checkered`, and Terrain3D 1.1.0 also uses its checker pattern when the texture list is empty. The scene now references a small project-owned grass texture asset through `Terrain3DAssets`; this keeps texturing within Terrain3D rather than introducing a parallel renderer. The texture is a lightweight SVG source asset. The headless smoke test checks that at least one Terrain3D texture asset is loaded.

The generated heightfield now uses a winding ridgeline, branching spurs, several distinct summit profiles, rolling lowlands, and a shallow basin. The output remains deterministic R16 data and the existing Terrain3D importer remains authoritative for rendering and collision.

The orbit camera is centered on the player. Right stick controls orbit; L2/R2 control zoom. Left-stick movement and A-button jumping remain unchanged. Zoom and pitch are clamped to keep the camera in a useful inspection range.

**Ocean water is now part of the main scene.** Terrain3D v1.1.0 provides an ocean clipmap mesh (`ocean_enabled`) that is generated and follows the terrain system; the scene uses Terrain3D's own clipmap-compatible ocean `ShaderMaterial` (`ocean_shader.gdshader`) through a project-owned resource. The material disables the default shader's strong light scattering, foam, refraction, and wave displacement for a calm, stable baseline; it uses a deep blue water color and the shader's depth-based shoreline fade. The prototype heightmap metadata defines sea level at normalized `0.20`; the importer maps this to world Y = 0 m (`height_offset = -sea_level * vertical_range`), matching the Terrain3D node origin and ocean surface. The heightfield continues below sea level outside the island (`ocean_floor_normalized = 0.04`), so the ocean clipmap covers submerged terrain rather than coinciding with a flat sea-level terrain shelf. The coastline is where the heightfield crosses sea level, with land rising above it. The initial water is intentionally calm; waves, reflections, refraction, shoreline foam, buoyancy, lakes, and rivers are later refinements.

## Steam Deck packaging and validation

Terrain3D's Linux/Vulkan support aligns with the Godot Forward+ project renderer. Upstream's Steam Deck guidance reports successful use but specifically recommends building from source; that guidance references an older Terrain3D/Godot combination. For the first target-device build, prefer a pinned v1.1.0 source build on Linux unless testing establishes that the release binary is suitable.

The CI/export workflow downloads the pinned v1.1.0 release archive for its addon and non-Linux platform binaries, then builds Linux debug/release GDExtension libraries from the matching source tag. It also applies two narrowly scoped compatibility guards to the pinned upstream editor addon: a default display scale when headless editor settings are absent, and a safe export hash when no Terrain3D node is selected. CI must fail on any `SCRIPT ERROR` during editor import, terrain import, or exported Linux runtime launch. A successful export alone does not establish Steam Deck compatibility.

The original demo scene is a fallback for project development, not a second terrain implementation.

## Visual iteration validation

- [x] Remove the explicitly enabled checkerboard debug display.
- [x] Add a project-owned Terrain3D texture asset and assert it loads in the smoke test.
- [x] Add right-stick orbit and L2/R2 zoom controls without changing player movement/jump mappings.
- [x] Replace the single dominant summit with multiple peaks, branching ridges, rolling hills, and a basin in the deterministic generator.
- [x] Enable Terrain3D 1.1.0 ocean clipmap, align it to the generated sea-level convention at world Y = 0, and keep the surrounding terrain below sea level.
- [x] Replace the placeholder StandardMaterial with Terrain3D's clipmap-compatible ocean shader and tune it for calm blue water with depth-based shoreline fading.
- [ ] Re-test water appearance, ocean coverage, and coastline in the exported Steam Deck build after the shader change.
- [ ] CI passes for the updated import, texture loading, camera scene, deterministic generator, and platform exports.
- [ ] Owner verifies the updated water and shoreline on Steam Deck.
- [ ] Camera framing and follow behavior are handled separately in [Issue #18](https://github.com/aatrostle/deck-game/issues/18).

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

Water waves/reflections/shoreline effects, buoyancy, lakes/rivers, vegetation, terrain painting/sculpting workflow, structures, final island dimensions, region partitioning/streaming, four-player terrain performance, and performance budgets remain follow-up work informed by the first playable terrain build.