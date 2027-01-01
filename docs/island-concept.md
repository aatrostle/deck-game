# Island world concept and art direction

_Status: Owner-approved visual direction, 2027-01-01. This is a high-level composition and style guide, not a final map, asset list, or terrain specification._

## Intent

Create one large, open, explorable island that feels like a cohesive place and can host a broad catalogue of mini-game locations. The strongest visual reference is the bright, simplified island environments of **Pilotwings 64**: readable low-poly forms, generous open space, a memorable landform, and a handful of distinct settlements and landmarks. The goal is not to reproduce its exact N64 limitations; it is to carry forward its clarity and simplicity in a modern, modest-fidelity 3D presentation.

The recent island concept images are exploratory visual references. Their geography and placement are illustrative rather than a locked map.

## Island composition

- **One dominant central mountain** is the island's defining silhouette and primary navigational landmark. Keep it visually distinct and recognizable from much of the island.
- Surround the mountain with lower rolling hills, ridgelines, broad grassy lowlands, and a few rocky rises. The island should read as open and traversable, not as an unbroken wall of mountains.
- The island is fully surrounded by ocean. Coastline variety should include sandy beaches, rocky cliffs, coves, headlands, and a small number of offshore rocks or islets.
- Include a small number of inland water features such as a lake, river, and waterfall where they help give regions identity.
- Preserve substantial open grassland and breathing room between settlements and landmarks. Do not fill every empty area with buildings, trees, or props.
- Use roads and paths to make the settlements and major landmarks feel connected, without turning the island into a dense road network.

## Settlements and landmarks

The current concept has a few recognizable places distributed around the island:

- **Main coastal town and harbor:** The largest settlement, with a compact cluster of simple buildings, a waterfront, docks, and a few boats.
- **Northern fishing village:** A smaller, quieter cluster on the north coast, with a short pier or docks, fishing boats, and a modest group of houses or utility buildings. A water tower is a useful silhouette landmark in the current concept.
- **Airport:** A simple runway, control tower, and a few support buildings. It should read clearly from a distance without requiring detailed airport infrastructure.
- **Farmland:** A small patchwork of geometric crop fields and one or two farm buildings, set within otherwise open countryside.
- **Lighthouse:** A distinct coastal landmark, preferably on a rocky offshore or near-shore point.
- **Mountain and water landmarks:** The central summit, lake, river, waterfall, bridges, and notable rock formations provide visual variety away from the settlements.

Additional isolated structures or lookout points can be explored later to make selected empty areas memorable, but they should remain sparse and purposeful. The exact building count, settlement footprints, road routes, and landmark coordinates are not fixed by this concept.

## Art direction

- Use a **stylized low-poly 3D look**, taking the simplicity and readability of Pilotwings 64 as the primary reference.
- Favor broad, faceted terrain forms and clear silhouettes over fine sculpted detail.
- Use simple, confident color regions: greens for grass and hills, restrained browns/greys for exposed rock, pale snow or stone only at the highest peak, warm sand at beaches, and saturated blue ocean and inland water.
- Keep materials and textures understated. Large color shapes and lighting should do most of the visual work; avoid photorealistic surface detail, dense texture variation, and noisy material patterns.
- Vegetation should be sparse and graphic at this stage: simple geometric tree shapes in small groves or clusters, not continuous dense forest coverage.
- Buildings should be compact, blocky, and easy to identify by silhouette and color. The settlements need to read as places from a distance, not as detailed architectural showcases.
- Maintain a bright, clear daytime presentation. Weather variations can be configured per challenge as defined elsewhere; this concept does not introduce dynamic weather changes.

The higher-fidelity island image remains useful as a geography and feature-inventory reference, but it is not the target asset fidelity. The lower-fidelity concept is the stronger guide for actual in-game style and complexity.

## Environment and gameplay implications

- The island is a shared authored world with distinct locations that can host mini-games; it should not be designed only around the current jetpack ring course.
- Landmark silhouettes and regional differences should make locations easy to recognize in overview/map transitions and from gameplay cameras.
- Keep the world visually varied without sacrificing openness: a few strong settlements and landmarks are preferable to uniform decoration.
- The island remains exposed daytime terrain with ocean, beaches, hills, mountains, forests, lakes, rivers, buildings, roads, and paths. Caves and underground spaces are out of scope for the initial environment.
- Terrain implementation continues to use Terrain3D as the sole terrain system. This concept does not prescribe a parallel terrain renderer, exact heightmap dimensions, region layout, or a final terrain-generation algorithm.

## Confirmed direction vs. open details

**Confirmed direction**
- Large, open island surrounded by ocean.
- One dominant central mountain as the defining landmark.
- Pilotwings 64-inspired, simplified low-poly art direction.
- Main coastal town, smaller northern fishing village, airport, farmland, lighthouse, and natural landmarks as the current concept's feature set.
- Keep meaningful open spaces between points of interest.

**Still open**
- Exact island outline, coastline geometry, settlement positions and footprints.
- Final building and prop counts, architectural theme, and individual landmark designs.
- Exact forest density, road/path network, and distribution of smaller points of interest.
- How many challenge locations the final island supports and their exact coordinates.
- Final terrain dimensions and generation parameters remain governed by the terrain work and its validation, not by this visual concept alone.

## Related documentation

- [Game design](design.md)
- [Terrain3D island prototype](terrain-prototype.md)
- [Terrain system and 1 km island decisions](decisions.md)
- [3D asset pipeline](asset-pipeline.md)
- [Party-game archetype](gameplay-archetype.md)
