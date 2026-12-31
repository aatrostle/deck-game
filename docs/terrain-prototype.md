# Terrain3D island prototype

_Status: The owner reports that the water looks correct near the island, but the distant outer surface still appears terrain-textured and ends at a hard square boundary. Matching ocean and terrain LOD counts did not change the Deck result, so that explanation is not confirmed. The current diagnostic build disables the ocean clipmap while leaving terrain rendering unchanged. This isolates whether the square/terrain-textured surface belongs to the terrain clipmap or the ocean clipmap. Camera movement/framing remains separate in [Issue #18](https://github.com/aatrostle/deck-game/issues/18)._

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

The prototype now has a scripted import path: tools/prepare_terrain3d.sh provisions the pinned addon, then tools/import_terrain.gd configures the upstream importer from metadata and saves the Terrain3D data directory. Keep generated terrain data out of Git initially unless the resulting resource size and reproducibility review justify committing it. The original starter scene remains at scenes/demo.tscn.

## Visual prototype iteration

The first Deck build showed Terrain3D's gray/hatched placeholder material. The scene had explicitly enabled `show_checkered`, and Terrain3D 1.1.0 also uses its checker pattern when the texture list is empty. The scene now references a small project-owned grass texture asset through `Terrain3DAssets`; the headless smoke test checks that at least one Terrain3D texture asset is loaded.

The generated heightfield uses a winding ridgeline, branching spurs, several distinct summit profiles, rolling lowlands, and a shallow basin. The output remains deterministic R16 data and the existing Terrain3D importer remains authoritative for rendering and collision.

The orbit camera is centered on the player. Right stick controls orbit; L2/R2 control zoom. Left-stick movement and A-button jumping remain unchanged. Camera framing and movement feel are tracked separately in [Issue #18](https://github.com/aatrostle/deck-game/issues/18).

**Ocean water is part of the main scene.** Terrain3D v1.1.0 provides a separate ocean clipmap mesh; the scene assigns Terrain3D's clipmap-compatible ocean `ShaderMaterial` through a project-owned resource. The shader is tuned for calm blue water and depth-based shoreline fading. The generated metadata defines sea level at normalized `0.20`; the importer maps that to world Y = 0 m, matching the Terrain3D node origin and ocean surface. The heightfield continues below sea level outside the island (`ocean_floor_normalized = 0.04`), so the ocean covers submerged terrain.

The ocean and terrain clipmaps have independent LOD settings and materials. Terrain3D v1.1.0 passes the configured ocean ShaderMaterial to a separate ocean mesher; its upstream documentation recommends the supplied `M_ocean.tres` as the baseline. The project's current resource uses the same pinned upstream ocean shader with calm-water parameter overrides. Matching the ocean LOD count to the terrain LOD count did not change the owner's reported visual defect, so LOD mismatch is not considered a confirmed cause. The current diagnostic scene temporarily sets `ocean_enabled = false` without changing terrain geometry or material. If the square, grass-textured surface remains, it is produced by the terrain clipmap; if it disappears, the ocean clipmap/material path is implicated. Restore ocean rendering after this one-build isolation check.

The initial water is intentionally calm; waves, reflections, refraction, shoreline foam, buoyancy, lakes, and rivers are later refinements.

## Steam Deck packaging and validation

Terrain3D's Linux/Vulkan support aligns with the Godot Forward+ project renderer. The CI/export workflow provisions the pinned v1.1.0 addon and builds Linux debug/release GDExtension libraries from the matching source tag. CI must fail on any `SCRIPT ERROR` during editor import, terrain import, or exported Linux runtime launch. A successful export alone does not establish Steam Deck compatibility.

The original demo scene is a fallback for project development, not a second terrain implementation.

## Visual iteration validation

- [x] Remove the explicitly enabled checkerboard debug display.
- [x] Add a project-owned Terrain3D texture asset and assert it loads in the smoke test.
- [x] Add right-stick orbit and L2/R2 zoom controls without changing player movement/jump mappings.
- [x] Replace the single dominant summit with multiple peaks, branching ridges, rolling hills, and a basin in the deterministic generator.
- [x] Enable Terrain3D ocean clipmap, align it to generated sea level at world Y = 0, and keep surrounding terrain below sea level.
- [x] Use Terrain3D's clipmap-compatible ocean shader for calm blue water and depth-based shoreline fading.
- [x] Add a diagnostic build with the ocean clipmap disabled to identify which clipmap produces the outer square surface.
- [ ] CI passes for the updated ocean coverage assertion and platform exports.
- [ ] Owner reports whether the square/grass-textured surface remains with ocean disabled; restore ocean after diagnosis.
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

Water waves/reflections/shoreline effects, buoyancy, lakes/rivers, vegetation, terrain painting/sculpting workflow, structures, final island dimensions, region partitioning/streaming, four-player terrain performance, and performance budgets remain follow-up work informed by the first playable terrain build.
