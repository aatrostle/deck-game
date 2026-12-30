# Godot island terrain prototype

_Status: implementation prototype in PR review; not yet validated by CI or on Steam Deck._

Related work: [Issue #14](https://github.com/aatrostle/deck-game/issues/14).

## Scope

The prototype proves the existing deterministic R16 heightmap can be loaded by Godot 4.8 and turned into visible terrain with matching collision. It deliberately excludes vegetation, region systems, terrain editing tools, LOD/HLOD, streaming, and performance tuning.

## Runtime approach

The prototype uses Godot-native nodes and resources:

- scripts/island_terrain.gd reads heightmap.r16 and metadata.json from res://assets/terrain/island/.
- It decodes row-major unsigned 16-bit little-endian samples using the metadata sea-level and vertical-range convention.
- It builds a colored ArrayMesh with generated vertex normals.
- It builds a HeightMapShape3D from the same decoded height samples for player collision.
- The existing scripts/player.gd controller is reused. The player is placed at the center sample's terrain height.
- scenes/main.tscn is the island prototype entry point. The original starter scene is retained as scenes/demo.tscn.

No Terrain3D plugin or other terrain dependency is added.

## Build and local editor workflow

The existing .github/workflows/build.yml now generates two datasets before Godot import:

1. build/island-terrain/ — default generator parameters (257 × 257, 2048 m horizontal size, 160 m vertical range) for the review artifact.
2. assets/terrain/island/ — the same deterministic seed and resolution, scaled to an 80 m horizontal test island and 16 m vertical range for the starter camera/player scale. This runtime directory is ignored by Git and packaged into the exported game by the existing export process.

To open the project locally, generate the ignored runtime files first:

~~~
python -m pip install -r tools/island_terrain/requirements.txt
python tools/island_terrain/generate.py --output-dir assets/terrain/island --world-size 80 --vertical-range 16
godot --path .
~~~

The generated 80 m dataset is a prototype scale only. It does not establish the final island's world dimensions.

## Terrain system tradeoffs

The native heightfield is the smallest way to validate data decoding, mesh creation, collision, and export without a third-party binary dependency. Its limitations are equally important: this implementation creates one fixed-resolution mesh and one heightmap collider, and it has no terrain sculpting workflow, clipmap LOD, region streaming, or foliage tooling.

Terrain3D remains a candidate, not an adopted dependency. Its advantages include terrain editing/import tools, clipmap LOD, and foliage instancing. Its additional risks are GDExtension binary/version compatibility, Linux export and packaging, and SteamOS runtime validation. This prototype does not claim to have evaluated Terrain3D compatibility; the native route is a baseline and fallback experiment, not a final terrain-system decision.

## Validation status

The updated headless smoke test checks that:

- The main scene loads the generated heightfield.
- The player lands on its heightmap collision.
- The existing movement action moves the player on the island.
- The original demo scene still loads with its player.

CI must still confirm Godot parsing/import, smoke-test behavior, and platform exports. Headless success cannot establish visual quality or performance. The owner must launch the build on Steam Deck to verify visible terrain and analog-stick movement before those criteria are considered met.

## Known limitations

- No water surface, vegetation, structures, terrain painting, or sculpting.
- Single 257 × 257 mesh and collider; no chunking or LOD.
- Prototype world scale (80 m × 80 m, 16 m vertical range) is chosen to fit the existing simple camera/controller demo, not as a final design decision.
- The camera is a fixed elevated view adapted from the starter scene; follow-camera behavior is not introduced.
- The generated heightmap is produced during CI and local setup rather than committed as a binary asset.
