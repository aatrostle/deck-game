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

1. Create a small island/region terrain blockout with recognizable coastlines and varied elevation. Compare a Godot-native/procedural approach with a Blender/heightmap workflow for remote editing, reproducibility, and Godot import.
2. Add a small set of representative natural assets (for example, a few tree and rock variants) and assess whether AI generation, scripted modeling, or instancing is the most useful route.
3. Add a small built-environment sample containing a building and a road/path segment to test modularity, materials, and placement.
4. View the assembled region from representative aerial gameplay camera distances in Godot. Record region readability, asset density, import results, file sizes, geometry/material counts, and follow-up Steam Deck validation needs.

This sequence prioritizes the island world and aerial presentation. It does not assume BMX track geometry or any particular challenge mechanics.

## Open questions

- Which AI generation provider, if any, is worth using for the first paid/private trial?
- Which terrain workflow best supports large island geography and repeated region iteration: Godot-native/procedural terrain, Blender Python, heightmaps, or a combination?
- How should the island be partitioned into regions, terrain chunks, and reusable asset sets for authoring and rendering?
- What asset folder/metadata convention best fits the repository and remote review workflow?
- What initial geometry and texture budgets are appropriate? Establish these from measured representative assets and Steam Deck testing, not arbitrary universal limits.
- Which generated assets, if any, are worth keeping as .blend source versus only preserving scripts and GLB output?
