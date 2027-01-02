#!/usr/bin/env python3
"""Generate the deterministic island heightfield, colour map and review previews.

Everything is laid out in world metres with the origin at the middle of the
island, so growing the world later does not move anything. The land rises from
the beaches to a central mountain, uneven at several scales, with separate
features on top. Each feature has a limited reach: editing one leaves the ground
elsewhere unchanged.
"""

from __future__ import annotations

import argparse
import json
import math
import random
import struct
from pathlib import Path
from typing import Any

import numpy as np
from PIL import Image

DEFAULT_SEED = 20261230
DEFAULT_WIDTH = 1024
DEFAULT_HEIGHT = 1024
## Distance from the first sample to the last: 1 m spacing at the default size.
DEFAULT_WORLD_SIZE = 1023.0
DEFAULT_VERTICAL_RANGE = 96.0
DEFAULT_SEA_LEVEL = 0.20
OCEAN_FLOOR_M = -10.0
ORIGIN_M = -512.0

# The ring race: start, then rings 1 to 15, as (x, z). Must match
# scenes/challenges/jetpack_ring_race.tscn (the challenge test checks the result).
ROUTE = [
    (-145, 301), (-197, 300), (-247, 283), (-283, 265), (-283, 231), (-297, 205),
    (-293, 165), (-275, 125), (-239, 95), (-195, 123), (-151, 137), (-101, 129),
    (-71, 169), (-73, 219), (-105, 261), (-145, 273),
]
# Ridges across the course: (leg ending at this ring, crest height, half length).
RIDGES = [(2, 13.0, 55.0), (5, 14.0, 50.0), (7, 17.0, 55.0), (11, 17.0, 50.0),
          (12, 15.0, 50.0), (14, 16.0, 50.0), (15, 13.0, 45.0)]
# The central mountain: (x, z, height, radius).
MOUNTAIN = (10.0, -80.0, 68.0, 220.0)
# Rounded hills: (x, z, height, radius). Overlapping ones run together.
HILLS = [
    # Foothills and spurs around the mountain.
    (-105, -165, 30.0, 110.0), (105, -185, 34.0, 120.0), (-60, -260, 22.0, 110.0),
    (130, -20, 22.0, 95.0), (-95, -20, 20.0, 100.0),
    # Northern range.
    (60, -320, 24.0, 120.0), (175, -300, 20.0, 100.0),
    # North west uplands.
    (-285, -240, 26.0, 120.0), (-205, -175, 24.0, 110.0), (-330, -145, 18.0, 90.0),
    # East downs.
    (285, -140, 20.0, 150.0), (345, -30, 14.0, 95.0), (230, -250, 16.0, 100.0),
    # Race country: the lookout under ring 8 and the two sides of the Notch.
    (-239, 95, 28.0, 75.0), (-150, 82, 27.0, 62.0), (-150, 194, 24.0, 62.0),
    # South hills.
    (30, 270, 20.0, 110.0), (105, 330, 15.0, 85.0), (-30, 365, 12.0, 80.0),
    # Western headland.
    (-385, 45, 19.0, 90.0),
]
# Level ground kept for later places: (x, z, height, flat radius, blend width).
SITES = [
    (-325.0, -45.0, 5.0, 55.0, 90.0),  # airfield
    (215.0, 285.0, 3.0, 40.0, 60.0),  # coastal town
    (-130.0, -385.0, 3.0, 28.0, 55.0),  # fishing village
]
# The coast as radius against bearing (degrees from east, clockwise on the map).
COAST = [
    (0, 450), (18, 415), (32, 425), (45, 405), (55, 345), (68, 410), (82, 470),
    (100, 435), (112, 478), (135, 455), (152, 415), (165, 455), (185, 462),
    (200, 405), (213, 415), (225, 490), (240, 450), (255, 360), (268, 385),
    (282, 465), (296, 470), (315, 445), (330, 370), (345, 435), (360, 450),
]
# Islets off the coast: (x, z, height, radius).
ISLETS = [
    (355, 355, 17.0, 52.0),  # lighthouse rock
    (-405, -300, 8.0, 28.0), (425, -250, 10.0, 34.0), (-170, -455, 7.0, 24.0),
    (465, 120, 6.0, 22.0),
]
# Water cut into the land: (points, half width, width of the banks, depth).
WATERS = [
    ([(-470, 262), (-372, 250), (-289, 236), (-281, 188)], 12.0, 30.0, 4.0),  # Stack Bay
    ([(-72, 180), (-72, 202)], 18.0, 20.0, 4.0),  # Race lagoon
    ([(215, -75), (245, -58), (262, -28), (250, -8)], 22.0, 50.0, 4.0),  # Upper lake
    ([(160, 82), (188, 98), (215, 92)], 24.0, 45.0, 4.0),  # Lower lake
    ([(250, -10), (222, 12), (228, 42), (205, 66), (196, 92)], 5.0, 22.0, 3.0),  # Stream
    ([(188, 98), (168, 128), (148, 158), (172, 192), (196, 222), (178, 252),
      (154, 281), (171, 318), (203, 350), (196, 395), (215, 470)],
     6.0, 24.0, 3.0),  # River to the sea
]
# Sea stacks: (x, z, top, radius). The only sheer rock on the island.
STACKS = [(-269, 256, 11.0, 3.0), (-298, 244, 15.0, 3.0), (-268, 219, 9.0, 3.0),
          (-308, 222, 13.0, 3.0), (-277, 194, 10.0, 3.0)]
SEABED = (40, 78, 96)
SAND = (214, 190, 128)
GRASS = (104, 148, 74)
DEEP_GRASS = (78, 122, 66)
ROCK = (132, 122, 110)
PEAK = (178, 172, 164)
SNOW = (232, 234, 236)


def _smooth(value):
    value = np.clip(value, 0.0, 1.0)
    return value * value * (3.0 - 2.0 * value)


def _noise(x, z, table, wavelength):
    """Smooth value noise in -1..1, fixed to world positions."""
    u, v = x / wavelength, z / wavelength
    column, row = np.floor(u).astype(int), np.floor(v).astype(int)
    fu, fv = _smooth(u - column), _smooth(v - row)
    size = table.shape[0]
    c0, c1, r0, r1 = column % size, (column + 1) % size, row % size, (row + 1) % size
    top = table[r0, c0] * (1 - fu) + table[r0, c1] * fu
    bottom = table[r1, c0] * (1 - fu) + table[r1, c1] * fu
    return top * (1 - fv) + bottom * fv


def _segment_distance(x, z, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = np.clip(((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
    return np.hypot(x - a[0] - t * dx, z - a[1] - t * dz)


def height_field(width: int, height: int, seed: int, world_size: float) -> list[float]:
    """Return row-major ground heights in metres above the sea."""
    rng = random.Random(seed)
    table = np.array([rng.uniform(-1.0, 1.0) for _ in range(128 * 128)]).reshape(128, 128)
    x, z = np.meshgrid(ORIGIN_M + np.arange(width) * (world_size / (width - 1)),
                       ORIGIN_M + np.arange(height) * (world_size / (height - 1)))

    # Bending the positions a little keeps shapes from looking drawn with compasses.
    wx = x + 14.0 * _noise(x + 311.0, z, table, 70.0)
    wz = z + 14.0 * _noise(x, z + 173.0, table, 70.0)

    bearing = np.degrees(np.arctan2(z, x)) % 360.0
    coast = np.interp(bearing, [c[0] for c in COAST], [c[1] for c in COAST])
    coast += 24.0 * _noise(x, z, table, 75.0) + 9.0 * _noise(x, z, table, 23.0)
    # Metres in from the shore; negative out at sea.
    inland = coast - np.hypot(x, z)

    # The land climbs from the beach towards the interior, uneven at three scales.
    interior = _smooth((inland - 20.0) / 220.0)
    uneven = (4.5 * _noise(x, z, table, 130.0) + 2.0 * _noise(x + 57.0, z, table, 55.0)
              + 0.7 * _noise(x, z + 91.0, table, 24.0))
    base = 2.2 + 6.0 * interior + uneven * (0.25 + 0.75 * _smooth((inland - 10.0) / 100.0))
    base = np.maximum(base, 2.8)

    # Hills share their height where they meet, so they join without stacking up.
    total = np.zeros_like(x)
    for cx, cz, top, radius in HILLS:
        share = np.clip(1.0 - ((wx - cx) ** 2 + (wz - cz) ** 2) / radius ** 2, 0.0, 1.0)
        total += (max(0.0, top - 6.0) * share ** 2) ** 3
    relief = np.cbrt(total)

    cx, cz, top, radius = MOUNTAIN
    angle = np.arctan2(wz - cz, wx - cx)
    # Spurs and gullies run down from the summit.
    spurs = 1.0 + 0.20 * np.sin(5.0 * angle + 0.7) + 0.10 * np.sin(9.0 * angle + 2.1)
    share = np.clip(1.0 - np.hypot(wx - cx, wz - cz) / (radius * spurs), 0.0, 1.0)
    # Concave flanks that steepen towards a rounded summit.
    peak = (top - 6.0) * (0.28 * share + 0.72 * share ** 2) * (1.0 + 0.05 * _noise(x, z, table, 30.0))
    relief = np.cbrt(relief ** 3 + peak ** 3)
    land = base + relief * _smooth(inland / 90.0)

    for sx, sz, level, flat, blend in SITES:
        share = _smooth((flat + blend - np.hypot(wx - sx, wz - sz)) / blend)
        land += (level - land) * share

    # A beach shelving into the sea.
    shore = _smooth((inland + 30.0) / 65.0)
    land = OCEAN_FLOOR_M + shore * (land - OCEAN_FLOOR_M)

    for cx, cz, top, radius in ISLETS:
        share = np.clip(1.0 - ((wx - cx) ** 2 + (wz - cz) ** 2) / radius ** 2, 0.0, 1.0)
        land = np.maximum(land, OCEAN_FLOOR_M + (top - OCEAN_FLOOR_M) * share)

    # Shores wander more than hills do.
    bx = wx + 12.0 * _noise(x + 19.0, z, table, 34.0)
    bz = wz + 12.0 * _noise(x, z + 47.0, table, 34.0)
    for points, half, bank, depth in WATERS:
        distance = np.minimum.reduce(
            [_segment_distance(bx, bz, a, b) for a, b in zip(points, points[1:])])
        # Higher ground gets a wider valley, so banks stay walkable.
        reach = bank + 1.5 * np.clip(land, 0.0, None)
        share = _smooth((half + reach - distance) / reach)
        land += (np.minimum(land, -depth) - land) * share

    # Ridges go on after the water, so they stay whole where they meet it.
    for a, b, crest in ridge_segments():
        length = math.dist(a, b)
        ux, uz = (b[0] - a[0]) / length, (b[1] - a[1]) / length
        along = (x - a[0]) * ux + (z - a[1]) * uz - length / 2.0
        across = (z - a[1]) * ux - (x - a[0]) * uz
        # Gently curved, and falling away into the ground at both ends.
        across = across - 6.0 * (2.0 * along / length) ** 2
        half_width = min(28.0, 1.7 * crest)
        cross = _smooth(1.0 - np.abs(across) / half_width)
        ends = _smooth((length / 2.0 - np.abs(along)) / (length * 0.35))
        top = crest + 1.0 * _noise(x, z, table, 14.0) * (1.0 - cross * ends * 0.5)
        land += np.maximum(0.0, top - land) * cross * ends

    for cx, cz, top, radius in STACKS:
        share = _smooth((radius + 5.0 - np.hypot(x - cx, z - cz)) / 5.0)
        land += np.maximum(0.0, top - land) * share

    return land.ravel().tolist()


def ridge_segments() -> list[tuple[tuple, tuple, float]]:
    """Each ridge crosses the middle of its leg at right angles."""
    ridges = []
    for ring, crest, half in RIDGES:
        a, b = ROUTE[ring - 1], ROUTE[ring]
        middle = ((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0)
        length = math.dist(a, b)
        across = (-(b[1] - a[1]) / length * half, (b[0] - a[0]) / length * half)
        ridges.append(((middle[0] - across[0], middle[1] - across[1]),
                       (middle[0] + across[0], middle[1] + across[1]), crest))
    return ridges


def generate_samples(
    width: int,
    height: int,
    seed: int,
    sea_level: float = DEFAULT_SEA_LEVEL,
    world_size: float = DEFAULT_WORLD_SIZE,
    vertical_range: float = DEFAULT_VERTICAL_RANGE,
) -> list[int]:
    """Return row-major unsigned 16-bit samples; sea level is an absolute normalized value."""
    if width < 3 or height < 3:
        raise ValueError("width and height must both be at least 3")
    if not 0.0 < sea_level < 1.0:
        raise ValueError("sea_level must be between 0 and 1")
    return [int(round(max(0.0, min(1.0, sea_level + metres / vertical_range)) * 65535.0))
            for metres in height_field(width, height, seed, world_size)]


def ground_colors(samples: list[int], width: int, height: int, world_size: float,
                  vertical_range: float, sea_level: float) -> list[tuple[int, int, int]]:
    """Seabed, sand, two greens, rock, pale heights and snow, blended into each other."""
    metres = ((np.array(samples, dtype=float) / 65535.0 - sea_level)
              * vertical_range).reshape(height, width)
    spacing_x = world_size / (width - 1)
    spacing_z = world_size / (height - 1)
    slope_z, slope_x = np.gradient(metres, spacing_z, spacing_x)
    slope = np.hypot(slope_x, slope_z)
    x, z = np.meshgrid(np.arange(width) * spacing_x, np.arange(height) * spacing_z)
    # Fixed patterns, used to break up the borders between colours.
    patch = np.sin(x / 41.0 + np.sin(z / 29.0)) * np.cos(z / 47.0 + np.sin(x / 33.0))
    ragged = np.sin(x / 7.0 + np.sin(z / 5.0)) * np.sin(z / 9.0 + np.sin(x / 6.0))

    color = np.empty((height, width, 3))
    color[:] = GRASS

    def blend(target, share) -> None:
        color[:] += (np.array(target) - color) * np.clip(share, 0.0, 1.0)[..., None]

    blend(DEEP_GRASS, 0.5 + 1.2 * patch)
    blend(SAND, (2.0 + 0.4 * ragged - metres) / 0.6)
    blend(ROCK, (slope - 0.75) / 0.25)
    blend(ROCK, (metres + 4.0 * ragged - 36.0) / 8.0)
    blend(PEAK, (metres + 3.0 * ragged - 48.0) / 6.0)
    blend(SNOW, (metres + 4.0 * ragged - 58.0) / 2.0)
    blend(SEABED, (-1.5 - metres) / 1.0)
    return [tuple(c) for c in np.rint(color).astype(int).reshape(-1, 3).tolist()]


def _write_images(samples: list[int], width: int, height: int, output: Path, world_size: float,
                  vertical_range: float, sea_level: float) -> None:
    # Pillow does not scale 16-bit samples when converting I;16 to L, so map the
    # high byte of each sample into the 8-bit review image.
    grayscale = Image.new("L", (width, height))
    grayscale.putdata([value >> 8 for value in samples])
    grayscale.save(output / "elevation.png", optimize=True)

    colors = ground_colors(samples, width, height, world_size, vertical_range, sea_level)
    # Terrain3D colour map: alpha is a roughness adjustment, and half is none.
    color_map = Image.new("RGBA", (width, height))
    color_map.putdata([color + (128,) for color in colors])
    color_map.save(output / "color.png")

    sea = int(round(sea_level * 65535.0))
    preview = Image.new("RGB", (width, height))
    preview.putdata([(36, 103, 145) if value <= sea else color
                     for value, color in zip(samples, colors)])
    preview.save(output / "island_preview.png", optimize=True)


def generate(
    output_dir: Path,
    seed: int = DEFAULT_SEED,
    width: int = DEFAULT_WIDTH,
    height: int = DEFAULT_HEIGHT,
    world_size: float = DEFAULT_WORLD_SIZE,
    vertical_range: float = DEFAULT_VERTICAL_RANGE,
    sea_level: float = DEFAULT_SEA_LEVEL,
) -> dict[str, Any]:
    if world_size <= 0 or vertical_range <= 0:
        raise ValueError("world_size and vertical_range must be positive")

    output_dir.mkdir(parents=True, exist_ok=True)
    samples = generate_samples(width, height, seed, sea_level, world_size, vertical_range)
    (output_dir / "heightmap.r16").write_bytes(struct.pack(f"<{len(samples)}H", *samples))

    metadata: dict[str, Any] = {
        "schema_version": 2,
        "generator": "tools/island_terrain/generate.py",
        "seed": seed,
        "format": "R16 unsigned 16-bit little-endian, row-major",
        "dimensions": {"width": width, "height": height},
        "horizontal_world_size_m": {"x": world_size, "z": world_size},
        "origin_m": {"x": ORIGIN_M, "z": ORIGIN_M},
        "vertical_range_m": vertical_range,
        "sea_level_normalized": sea_level,
        "ocean_floor_normalized": sea_level + OCEAN_FLOOR_M / vertical_range,
        "height_decode": "world_y_m = (sample / 65535 - sea_level_normalized) * vertical_range_m",
        "sample_count": len(samples),
        "sample_min": min(samples),
        "sample_max": max(samples),
        "parameters": {
            "width": width,
            "height": height,
            "world_size": world_size,
            "vertical_range": vertical_range,
            "sea_level": sea_level,
        },
    }
    (output_dir / "metadata.json").write_text(
        json.dumps(metadata, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    _write_images(samples, width, height, output_dir, world_size, vertical_range, sea_level)
    validate_outputs(output_dir)
    return metadata


def validate_outputs(output_dir: Path) -> dict[str, Any]:
    metadata_path = output_dir / "metadata.json"
    heightmap_path = output_dir / "heightmap.r16"
    if not metadata_path.is_file() or not heightmap_path.is_file():
        raise ValueError("metadata.json and heightmap.r16 are required")
    metadata = json.loads(metadata_path.read_text(encoding="utf-8"))
    width = int(metadata["dimensions"]["width"])
    height = int(metadata["dimensions"]["height"])
    raw = heightmap_path.read_bytes()
    expected_bytes = width * height * 2
    if len(raw) != expected_bytes:
        raise ValueError(f"heightmap byte length {len(raw)} != expected {expected_bytes}")
    samples = struct.unpack(f"<{width * height}H", raw)
    if min(samples) != metadata["sample_min"] or max(samples) != metadata["sample_max"]:
        raise ValueError("metadata sample range does not match heightmap")
    if metadata["sample_count"] != width * height:
        raise ValueError("metadata sample_count does not match dimensions")
    with Image.open(output_dir / "elevation.png") as elevation:
        if elevation.size != (width, height):
            raise ValueError("elevation.png dimensions do not match heightmap")
        if elevation.mode != "L" or elevation.getextrema()[0] == elevation.getextrema()[1]:
            raise ValueError("elevation.png must be an 8-bit grayscale image with tonal variation")
        expected_preview = [sample >> 8 for sample in samples]
        if list(elevation.getdata()) != expected_preview:
            raise ValueError("elevation.png pixels do not match the R16 heightmap")
    for name in ("island_preview.png", "color.png"):
        with Image.open(output_dir / name) as image:
            if image.size != (width, height):
                raise ValueError(f"{name} dimensions do not match heightmap")
    return metadata


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, default=Path("build/island-terrain"))
    parser.add_argument("--seed", type=int, default=DEFAULT_SEED)
    parser.add_argument("--width", type=int, default=DEFAULT_WIDTH)
    parser.add_argument("--height", type=int, default=DEFAULT_HEIGHT)
    parser.add_argument("--world-size", type=float, default=DEFAULT_WORLD_SIZE)
    parser.add_argument("--vertical-range", type=float, default=DEFAULT_VERTICAL_RANGE)
    parser.add_argument("--sea-level", type=float, default=DEFAULT_SEA_LEVEL)
    args = parser.parse_args()
    metadata = generate(
        args.output_dir, args.seed, args.width, args.height,
        args.world_size, args.vertical_range, args.sea_level,
    )
    print(json.dumps(metadata, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
