# 3D asset creation and integration workflow

_Status: discovery research draft, 2026-12-30. The recommendations below are proposals for evaluation, not owner-approved decisions._

Related work: [GitHub issue #14](https://github.com/aatrostle/deck-game/issues/14).

## Goals and constraints

The asset workflow must be operable by coding agents without requiring the owner to use a desktop modeling application. It should preserve editable, reproducible source where practical; support both generated and deterministic geometry; import reliably into Godot 4.8; and produce assets appropriate for the project's stylized low-poly direction and Steam Deck target.

The initial proof of concept should represent the actual world the game needs: a large, stylized low-poly island with multiple regions and basic geography. Players will primarily be flying around the island and viewing it from the sky. The asset workflow therefore needs to address both broad landforms and the visual dressing that makes regions readable from an aerial perspective.

Representative asset problems should include:

- Island terrain and geography: coastlines, elevation changes, hills, ridges, valleys, beaches, and transitions between regions.
- Regional environment assets: vegetation, rock formations, water edges, and other recognizable natural features.
- Built environment: buildings, roads, paths, and small clusters of structures that help distinguish regions.

The island is the shared world containing challenge locations; players are not currently expected to explore it to discover challenges. Do not assume specific challenge mechanics or add gameplay geometry requirements that have not been established.

The project has not yet established numeric polygon, texture, draw-call, or per-asset memory budgets. Those should be measured with representative scenes and on Steam Deck rather than guessed.

## Candidate division of responsibilities

| Asset problem | Candidate primary method | Why |
|---|---|---|
| Island landforms and broad terrain | Evaluate Godot terrain/procedural approaches and deterministic Blender or heightmap workflows | Large-scale geography, coastlines, region boundaries, and aerial silhouettes need coherent control and predictable iteration. |
| Vegetation, rocks, and natural landmarks | AI text/image-to-3D as a candidate source, plus procedural/instanced approaches | AI may help create distinctive hero assets; repeated foliage and rocks may be better handled with efficient reusable variants. |
| Buildings, roads, paths, and regional structures | Blender Python or Godot-native/procedural construction, with AI generation as visual exploration where useful | Reproducible dimensions, part boundaries, materials, and placement matter across the island. |
| Water, shorelines, and region transitions | Godot-native materials/geometry and/or deterministic terrain tooling | These features affect large portions of the island and should be controllable as a coherent world system rather than isolated generated props. |
| Simple collision, trigger volumes, and gameplay-only shapes | Godot-native nodes/resources | Keep gameplay behavior and collision explicit in the engine rather than hidden in opaque generated meshes. |

This is a proposed allocation to test, not a final rule. A terrain-focused experiment should compare how terrain shape, coastline, elevation, and region boundaries can be authored and revised remotely. Since players primarily view the island from the air, evaluate silhouette and readability at gameplay camera distances, not just close-up asset detail.

## Candidate workflow

1. **Asset brief.** Record purpose, approximate dimensions, world scale, orientation, origin/pivot, expected viewing distance, material style, collision needs, and whether the asset is static or animated.
2. **Create source.** Choose a deterministic Blender Python script, an AI generation task, or Godot-native geometry. Keep prompts, parameters, scripts, and reference-image provenance.
3. **Refine.** Use Blender in background mode for scripted cleanup, mesh processing, material setup, previews, and export. Do not require interactive Blender use for routine iteration.
4. **Export.** Produce a GLB as the initial engine interchange candidate.
5. **Import.** Add the GLB to the Godot project and let Godot's importer generate its runtime resources.
6. **Validate.** Run automated structural/import checks and produce a preview render. Inspect island-scale silhouette, region readability from the air, terrain transitions, material appearance, and representative camera distances in a Godot scene.
7. **Review and revise.** Preserve the editable source and update the asset brief/metadata when the asset changes. Do not treat a generated mesh as game-ready solely because generation succeeded.

## Formats and source preservation

### Proposed format roles

- **GLB (.glb):** preferred interchange and runtime asset candidate. It packages mesh and materials/textures into one binary file and is directly supported by Godot's glTF 2.0 importer.
- **Blender Python (.py):** preferred reproducible source for procedural assets. A script can rebuild the model and export GLB without an interactive session.
- **Blender project (.blend):** retain when meaningful manual refinement or Blender-specific source data cannot be reconstructed from scripts. Avoid requiring every project contributor to install Blender just to import a game asset.
- **Other formats:** OBJ/FBX should be accepted only when a specific source or pipeline requires them, not used as the default interchange format.

Godot 4.8 recommends glTF 2.0 and supports both .gltf and .glb. Its direct .blend importer invokes Blender to export glTF, so it requires Blender to be installed and configured on the machine importing the project. A checked-in GLB avoids that dependency for ordinary game builds.

### Candidate repository layout

A small per-asset folder could keep the runtime asset next to its reproducible source and review materials:

~~~text
assets/
  environment/
    pine_tree_01/
      pine_tree_01.glb
      generate.py
      asset.json
      preview.png
~~~

This is an example to evaluate, not an adopted convention. Keep generated caches and disposable intermediates out of version control. Retain source scripts, source references that the project has rights to use, and concise metadata needed to recreate or audit the asset.

## Initial validation checklist

Every imported asset should be checked for:

- Scale and dimensions in Godot world units.
- Forward/up orientation, origin, and pivot placement.
- Mesh bounds, triangle/vertex counts, and unexpected disconnected or degenerate geometry.
- Normals, winding, visible backfaces, and silhouette.
- Material assignments, texture presence, texture dimensions, and missing external dependencies.
- Collision purpose and shape where relevant; do not automatically generate detailed collision for decorative environment assets.
- Successful Godot 4.8 headless import and a loadable scene/resource.
- Preview from representative gameplay distances and lighting.
- Runtime cost in a representative scene, followed by real Steam Deck measurement before claiming performance suitability.

Numeric budgets should be established after measuring the first representative assets in context. Four-player rendering performance is separately tracked in [issue #11](https://github.com/aatrostle/deck-game/issues/11).

## Island terrain workflow research (initial findings)

### Hybrid authoring is the leading direction to evaluate

Procedural generation does not need to mean runtime-random terrain. For this project, a more controllable workflow is likely:

1. Generate a deterministic base island heightfield from a seed and a small set of authored parameters, or commission/source a manually authored heightmap.
2. Import the heightmap into a terrain editor and sculpt the important geography: island silhouette, mountain ranges, valleys, bays, beaches, lakes and river courses.
3. Define distinct regions deliberately, using terrain shape, elevation, terrain materials and vegetation rules to make them recognizable from aerial views.
4. Save the resulting terrain as a stable project asset. Use procedural tools for repeatable edits and secondary detail, not to unexpectedly regenerate the approved island.
5. Scatter reusable environment assets using deterministic placement rules and per-region masks.

This keeps the large-scale world artistically directed while using procedural tools for repeatable labor. A fully procedural island remains an option, but there is no requirement to make the final landform random or endlessly regenerable.

### Terrain3D is the first Godot terrain candidate

Initial documentation review identifies [Terrain3D](https://github.com/TokisanGames/Terrain3D) as the strongest first candidate to prototype:

- It is a C++ GDExtension terrain system with GPU-driven geometry clipmap rendering.
- Its terrain mesh has built-in LOD; its documentation describes allocating terrain regions so unused areas do not incur the same VRAM/storage cost as populated regions.
- It supports heightmap import, sculpting, holes, texture painting and foliage instancing.
- The current Asset Library listing advertises builds for Godot 4.3–4.8+ on Windows, Linux and macOS. Its platform documentation lists Linux and Forward+ Vulkan as supported and includes a Steam Deck section reporting an earlier successful test. This is encouraging, not proof of performance on our project or current SteamOS.
- It is MIT-licensed according to its repository.

References:
- [Terrain3D repository](https://github.com/TokisanGames/Terrain3D)
- [Terrain3D supported platforms](https://terrain3d.readthedocs.io/en/stable/docs/platforms.html)
- [Terrain3D system architecture](https://terrain3d.readthedocs.io/en/stable/docs/system_architecture.html)

**Important caveat:** Terrain3D is a third-party GDExtension, not a built-in Godot feature. We must validate the exact Godot 4.8/Linux binaries, export behavior, Steam Deck runtime, and maintenance/release compatibility before adopting it. The older Zylann HeightMap terrain plugin supports Godot 4.6+ but its maintainer says it is no longer in active feature development, so it is a secondary comparison rather than the lead candidate.

### Heightmap generation and import

Terrain3D's heightmap documentation recommends 16- or 32-bit source data and EXR or R16 for import. Eight-bit heightmaps can create visible terracing and should not be used for the main landform.

Candidate sources include:
- A procedural generator or custom Python script producing a 16-bit heightmap.
- A manually authored or commissioned heightmap, then refined in a terrain editor.
- External terrain-generation applications such as Gaea, World Machine, World Creator or Houdini, provided export format, cost and commercial-use terms are acceptable.

Terrain3D documents importing heightmaps from these tools and explains the importance of matching horizontal pixel spacing, vertical scale, and sea-level offset. Its documentation also notes that control/splat maps from commercial tools are not automatically imported as a general feature, so material masks may require conversion or recreation.

References:
- [Terrain3D heightmaps](https://terrain3d.readthedocs.io/en/stable/docs/heightmaps.html)
- [Terrain3D importing data](https://terrain3d.readthedocs.io/en/stable/docs/importing_data.html)

For our stylized island, we should avoid committing to real-world terrain accuracy. The heightmap is a convenient representation of shape, not a requirement to base the island on real geography.

### Vegetation and environment placement

The likely pattern is a small library of authored, reusable low-poly meshes (trees, shrubs, rocks and landmarks), placed by deterministic rules:

- Use region masks and slope/elevation constraints so vegetation follows geography rather than appearing uniformly everywhere.
- Use seeded placement so the same source terrain and parameters reproduce the same result.
- Use MultiMeshInstance3D for large groups of repeated meshes where appropriate. Godot documents MultiMesh as an efficient way to draw many copies of one mesh.
- Partition large MultiMesh groups into spatial cells. Godot notes that distant instances in one MultiMesh share a single LOD decision and cannot be individually frustum/occlusion culled; separate nodes improve culling granularity.
- Keep distinctive landmarks and buildings as separate scene instances where they need independent visibility, collision, interaction or LOD behavior.

Terrain3D advertises foliage instancing with multiple LOD levels and a shadow impostor. This should be compared against ordinary Godot MultiMesh placement rather than assumed to be the universal answer.

References:
- [Godot MultiMeshInstance3D](https://docs.godotengine.org/en/4.8/classes/class_multimeshinstance3d.html)
- [Terrain3D foliage instancing](https://terrain3d.readthedocs.io/en/stable/docs/instancer.html)
- [Terrain3D performance tips](https://terrain3d.readthedocs.io/en/stable/docs/performance.html)
- [Godot mesh LOD](https://docs.godotengine.org/en/4.8/tutorials/3d/mesh_lod.html)

### LOD and aerial viewing

Use multiple layers of simplification rather than one LOD mechanism for everything:

1. **Terrain LOD:** Terrain3D's clipmap terrain is designed to reduce terrain mesh detail with distance.
2. **Mesh LOD:** Godot automatically generates mesh LODs for imported 3D scenes such as GLB/glTF. This is useful for trees, rocks and buildings.
3. **HLOD / visibility ranges:** Use visibility ranges to replace groups of detailed objects with simpler distant representations where individual mesh LOD is insufficient.
4. **Vegetation density:** Reduce or omit small vegetation with distance; use impostors or simplified silhouettes for distant forest masses.
5. **Spatial partitioning:** Group repeated instances into manageable cells so whole groups can be culled and assigned sensible LOD behavior.

Godot's mesh LOD selection is screen-space based and accounts for camera FOV and viewport resolution. Its documentation also warns that all instances in one MultiMesh use the same LOD level, so large scattered groups should be split spatially. The project has up to four independent player viewports, so LOD must be evaluated from multiple camera positions and not just a single editor camera.

References:
- [Godot 4.8 mesh LOD](https://docs.godotengine.org/en/4.8/tutorials/3d/mesh_lod.html)
- [Godot 4.8 visibility ranges (HLOD)](https://docs.godotengine.org/en/4.8/tutorials/3d/visibility_ranges.html)

### Initial recommendation (not yet an approved decision)

Prototype Terrain3D first, using a small island section rather than building the entire world. Compare:
- Imported 16-bit heightmap plus manual sculpting in Terrain3D.
- A deterministic procedural heightmap generator plus Terrain3D sculpting.
- A manually authored terrain/mesh route only if Terrain3D proves too limiting for the desired stylized silhouette or shoreline shapes.

The prototype should include coast, beach, low hills, one mountain/ridge, a valley or lake, and at least two visually distinct vegetation regions. View it from the intended aerial camera at several heights and angles. Then profile it with one and four player viewports on Steam Deck before selecting budgets or committing to the extension.

## AI generation candidates

### Meshy

Meshy exposes text-to-3D, image-to-3D, model processing, and related operations through a REST API. Its current API documentation describes API v2. Meshy also advertises a remote MCP server and CLI for agent-oriented use.

- [Meshy API v2](https://docs.meshy.ai/en/api/v2)
- [Text-to-3D](https://docs.meshy.ai/en/api/v2/text-to-3d)
- [Image-to-3D](https://docs.meshy.ai/en/api/v2/image-to-3d)
- [Meshy API / MCP overview](https://www.meshy.ai/api)

The quickstart says API-key creation requires Pro or higher. Treat API access and credit cost as an explicit dependency to verify before selecting it.

### Tripo

Tripo exposes text-to-model, image-to-model, multi-view generation, and post-processing endpoints through its developer API.

- [Tripo API quickstart](https://developers.tripo3d.ai/en/docs/quick-start)
- [Tripo developer documentation](https://developers.tripo3d.ai/en)

Its API uses asynchronous generation tasks and returns downloadable model URLs. The provider's current licensing and retention terms should be checked for the exact plan and generation method used.

### Evaluation method

Do not select a provider based only on attractive preview renders. Use the same small set of prompts/reference views and compare:

- Match to the intended low-poly art direction.
- Control over dimensions, silhouette, and polycount.
- Topology and editability after export.
- UVs, materials, texture size, and number of material slots.
- Repeatability and ability to refine a prior result.
- Agent integration, authentication, rate limits, cost per accepted asset, and generated-file retention.
- Commercial rights, privacy, and attribution requirements for the plan used.

AI generation should initially be treated as an optional source of candidate geometry, not a required dependency for every asset.

## Repository storage considerations

GitHub warns when regular Git files exceed 50 MiB and blocks files larger than 100 MiB. Git LFS stores pointers in Git and stores the actual objects separately; storage and download bandwidth are quota/billing considerations, and each changed version of an asset adds another full object.

- [GitHub large-file guidance](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github)
- [Git LFS behavior and file limits](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-git-large-file-storage)
- [Git LFS billing](https://docs.github.com/en/billing/concepts/product-billing/git-lfs)

**Proposal:** keep early GLB assets in ordinary Git while they remain modest in size; compress/resize textures and avoid committing unnecessary source renders or intermediates. Do not adopt Git LFS until measured asset sizes and revision history demonstrate a real need. A separate asset distribution strategy can be evaluated if the repository grows substantially.

## Licensing and provenance

Commercial release on Steam makes the generation plan and source-material rights important.

- Meshy's terms describe paid-plan output ownership/private use and free-plan output under CC BY 4.0 with attribution. Its API quickstart also says API keys require Pro or higher. See [Meshy terms](https://www.meshy.ai/terms-of-use) and [API quickstart](https://docs.meshy.ai/en/api/quick-start).
- Tripo's terms distinguish free outputs from paid outputs; paid content can be commercially used subject to the terms, while free outputs have a different public-rights arrangement. See [Tripo terms](https://www.tripo3d.ai/terms) and [commercial-use summary](https://www.tripo3d.ai/help/privacy-policy/how-to-use-tripo-models-commercially).

These are provider summaries/terms, not legal advice. Before a generated asset is accepted for release, record the provider, model/version, generation date, plan/entitlement, visibility setting, applicable license/attribution, and provenance/rights for input images. Avoid references containing third-party characters, brands, or artwork unless the project has the necessary rights. Prefer private paid outputs for proprietary game assets, subject to review of the full applicable terms.

## Proposed proof-of-concept sequence

1. Build a small terrain proof of concept with Terrain3D: import a 16-bit heightmap, sculpt coastlines and elevation, and create at least two readable regions.
2. Compare a manually authored/commissioned heightmap with a deterministic procedural heightmap; assess how easily each can be revised and preserved as a stable asset.
3. Add reusable low-poly tree and rock variants. Compare Terrain3D foliage instancing with Godot MultiMeshInstance3D and deterministic, region-aware placement.
4. Add terrain and vegetation LOD, spatial grouping/HLOD, and test from several aerial camera distances.
5. Profile one- and four-player viewport configurations on Steam Deck. Record visual quality, frame time, memory, geometry/material counts, asset sizes, and plugin/export risks before adopting budgets or tools.

This sequence prioritizes the island world and aerial presentation. It does not assume BMX track geometry or any particular challenge mechanics.

## Open questions

- Which AI generation provider, if any, is worth using for the first paid/private trial?
- Which terrain workflow best supports large island geography and repeated region iteration: Godot-native/procedural terrain, Blender Python, heightmaps, or a combination?
- How should the island be partitioned into regions, terrain chunks, and reusable asset sets for authoring and rendering?
- What asset folder/metadata convention best fits the repository and remote review workflow?
- What initial geometry and texture budgets are appropriate? Establish these from measured representative assets and Steam Deck testing, not arbitrary universal limits.
- Which generated assets, if any, are worth keeping as .blend source versus only preserving scripts and GLB output?


## Prototype execution plan (owner-confirmed workflow)

The first project build has now been tested on the owner's Steam Deck: it launches, displays the existing demo scene, and accepts at least one analog-stick input to move the player. This establishes a working baseline for delivering and manually testing prototype builds on the target device. It does not yet validate terrain rendering, performance, or full controller support.

The next experiment should be a small, end-to-end island terrain prototype that reuses the existing demo game and player/controller setup. It should not become a separate throwaway project or replace the current demo scene as the game's main scene.

### Agreed implementation sequence

1. **Generate a deterministic heightfield in-repository.** Add a Python script and checked-in parameter/configuration files. A seed and explicit parameters must reproduce the same island. Start with a deliberately small stylized island containing a readable coastline, beach shelf, hills, a ridge or mountain, and a valley or lake. Avoid runtime-random terrain.
2. **Produce engine-ready data and review previews.** Write a 16-bit raw/R16 heightmap plus a JSON sidecar containing dimensions, horizontal world size, vertical range/scale, sea-level convention, and seed/parameters. Also produce lightweight PNG previews (for example, grayscale elevation and a colorized top-down view) for convenient review. Do not use an 8-bit PNG as the authoritative height source.
3. **Automate generation and validation in GitHub Actions.** Add a manually triggered prototype workflow that installs pinned Python dependencies if needed, runs the generator and its tests, validates output dimensions/ranges/metadata, and uploads the generated heightmap, metadata, previews, and logs as an artifact. Keep generated binaries and disposable previews out of Git initially; commit the generator, configuration, tests, and workflow.
4. **Integrate into the existing Godot demo.** Use a dedicated prototype scene/resource inside the existing project and preserve the current player, controller input, and a usable camera. The island should be loadable in the same game build as the existing demo so the owner can test it on Steam Deck. Keep the current main scene as the fallback/demo entry point until the prototype is stable; provide a deliberate way to launch the island test scene without disrupting the baseline.
5. **Evaluate Terrain3D in isolation before adoption.** Terrain3D remains the leading terrain-system candidate, not an approved production dependency. Pin a specific compatible release and verify Godot 4.8 Linux import/export and Steam Deck runtime. If the GDExtension creates a build or deployment blocker, record it and compare a small Godot-native heightfield mesh route rather than blocking the entire experiment.
6. **Review on device before expanding scope.** First confirm the island loads and the player/controller can move in the scene on Steam Deck. Then inspect coastline and terrain readability from representative aerial views. Only after that add vegetation, region-aware scattering, LOD/HLOD, and performance measurements.

### How the existing build pipeline fits

The repository already has a GitHub Actions build workflow that installs Godot 4.8, imports the project headlessly, runs the smoke test, and exports Linux, Windows, and macOS builds. Extend or complement this existing workflow rather than introducing a separate build system. The generator can initially run as a separate manually triggered workflow so terrain iteration does not make every normal game build depend on Python tooling.

Headless CI is appropriate for deterministic generation, metadata checks, Godot import, scene/resource loading, and export validation. Do not assume headless mode can produce trustworthy visual screenshots; visual inspection should use generated map previews and the actual game build unless a rendering-capable CI setup is explicitly validated.

### Prototype success criteria

- The same generator inputs produce byte-for-byte or numerically identical heightfield data.
- The generated raw heightmap and metadata agree on dimensions and scale, and automated tests reject malformed output.
- A preview artifact is available from GitHub Actions for review without requiring desktop software.
- The terrain is integrated into the existing Godot project and can be launched with the existing player/controller setup intact.
- A prototype build launches on Steam Deck, the island is visible, and at least one analog stick moves the player in that environment.
- Terrain3D compatibility and any fallback decision are documented. No performance or production-readiness claim is made until measured on device.

The prototype is intentionally staged: first prove deterministic generation and reviewability, then prove Godot integration, then prove the complete playable loop on Steam Deck. Vegetation systems, final island scale, production terrain architecture, and performance budgets remain open until those experiments provide evidence.


## First implementation increment: deterministic island heightfield

The first implementation is intentionally limited to reproducible base-terrain data and review artifacts. It does not yet integrate terrain into Godot or select a runtime terrain system.

Source:
- `tools/island_terrain/generate.py` — deterministic seeded heightfield generator and output validator.
- `tools/island_terrain/requirements.txt` — pinned Pillow dependency used only for preview images.
- `tools/island_terrain/tests/` — unit tests for seed repeatability, binary output, metadata, preview dimensions, and malformed output rejection.
- `.github/workflows/build.yml` — generates the default review files and uploads them as a 14-day artifact on each build run, including branch pushes.
- `.github/workflows/island-heightmap.yml` — manually triggered custom-seed/resolution workflow. GitHub only exposes `workflow_dispatch` after the workflow file is present on the default branch; until this PR is merged, use the artifact from the regular build workflow.

Default prototype parameters:
- Seed: `20261230`
- Resolution: `257 × 257`
- Horizontal world size: `2048 × 2048` metres
- Vertical range: `160` metres
- Normalized sea level: `0.20`

The authoritative height source is row-major unsigned 16-bit little-endian R16. The sidecar metadata specifies the sample dimensions, world dimensions, vertical decode convention, seed, and generation parameters. PNG files are review-only previews and must not be used as the authoritative terrain source.

The existing build workflow runs the Python tests, generates the default review files, and uploads them as a 14-day Actions artifact. The build workflow currently triggers on pushes and manual dispatch (not the `pull_request` event); pushes to this PR branch therefore start builds. Its concurrency setting cancels an in-progress run when a newer commit is pushed to the same ref. Generated files are written under `build/island-terrain/` and remain outside version control.

**Preview correction:** the first grayscale PNG conversion saturated 16-bit samples to white. The generator now explicitly maps each R16 sample into 8-bit grayscale, and validation checks that every preview pixel matches the source heightmap.

**Current limitation:** this increment establishes deterministic generation and reviewability only. It does not yet prove that the R16 convention imports correctly into Terrain3D, that a Godot-native heightfield renders correctly, or that a playable terrain scene exports or runs on Steam Deck. Those are the next integration experiments; Terrain3D remains unadopted.
