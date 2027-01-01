#!/usr/bin/env python3
"""Generate the deterministic island heightfield, colour map and review previews.

Everything is laid out in world metres with the origin at the middle of the
island, so growing the world later does not move anything. The land is a plain
base plus separate features, each with a limited reach: editing one leaves the
ground elsewhere unchanged.
"""

from __future__ import annotations

import argparse
import json
import math
import random
import struct
from pathlib import Path
from typing import Any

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
# Rock walls across the course: (leg ending at this ring, crest height, half length).
WALLS = [(2, 13.0, 40.0), (5, 15.0, 34.0), (7, 21.0, 40.0), (11, 19.0, 38.0),
         (12, 17.0, 36.0), (14, 18.0, 38.0), (15, 14.0, 30.0)]
WALL_HALF_WIDTH = 10.0
# Flat-topped rock: (x, z, top, radius, width of the slope around it).
MESAS = [
    # The two sides of the Notch.
    (-151, 97, 30.0, 16.0, 14.0), (-150, 177, 28.0, 16.0, 14.0),
    # Sea stacks in the bay.
    (-269, 256, 11.0, 3.0, 5.0), (-298, 244, 15.0, 3.0, 5.0), (-268, 219, 9.0, 3.0, 5.0),
    (-308, 222, 13.0, 3.0, 5.0), (-277, 194, 10.0, 3.0, 5.0),
    # Canyon country.
    (-300, -250, 30.0, 35.0, 12.0), (-210, -230, 24.0, 28.0, 10.0),
    (-290, -150, 20.0, 30.0, 10.0), (-200, -135, 28.0, 32.0, 12.0),
    # East plateau.
    (265, -125, 16.0, 95.0, 35.0),
    # West cliffs.
    (-385, -20, 26.0, 40.0, 10.0), (-370, 70, 20.0, 30.0, 10.0),
]
# Round hills: (x, z, height, radius).
HILLS = [
    # Lookout, under ring 8.
    (-239, 95, 32.0, 55.0),
    # North mountains.
    (-100, -300, 46.0, 110.0), (20, -340, 60.0, 130.0), (140, -290, 42.0, 105.0),
    # South hills.
    (30, 270, 20.0, 70.0), (100, 300, 15.0, 60.0), (60, 350, 12.0, 50.0),
    # Lake country surrounds.
    (330, 60, 14.0, 60.0), (170, 190, 10.0, 55.0),
]
# Water cut into the land: (points, half width).
WATERS = [
    ([(-470, 262), (-372, 250), (-289, 236), (-281, 188)], 30.0),  # Stack Bay
    ([(-72, 180), (-72, 202)], 27.0),  # Race lagoon
    ([(215, 115), (255, 140)], 30.0),
    ([(280, 210), (285, 235)], 24.0),
    ([(190, 245), (200, 250)], 22.0),
]
SEABED = (40, 78, 96)
SAND = (214, 190, 128)
GRASS = (104, 148, 74)
ROCK = (132, 122, 110)
PEAK = (178, 172, 164)


def _smoothstep(value: float) -> float:
    value = max(0.0, min(1.0, value))
    return value * value * (3.0 - 2.0 * value)


def _segment_distance(x: float, z: float, a: tuple, b: tuple) -> float:
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz)))
    return math.hypot(x - a[0] - t * dx, z - a[1] - t * dz)


def wall_segments() -> list[tuple[tuple, tuple, float]]:
    """Each wall crosses the middle of its leg at right angles."""
    walls = []
    for ring, crest, half in WALLS:
        a, b = ROUTE[ring - 1], ROUTE[ring]
        middle = ((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0)
        length = math.dist(a, b)
        across = (-(b[1] - a[1]) / length * half, (b[0] - a[0]) / length * half)
        walls.append(((middle[0] - across[0], middle[1] - across[1]),
                      (middle[0] + across[0], middle[1] + across[1]), crest))
    return walls


def height_field(width: int, height: int, seed: int, world_size: float) -> list[float]:
    """Return row-major ground heights in metres above the sea."""
    rng = random.Random(seed)
    phases = [rng.uniform(-math.pi, math.pi) for _ in range(8)]
    step_x = world_size / (width - 1)
    step_z = world_size / (height - 1)
    xs = [ORIGIN_M + column * step_x for column in range(width)]
    zs = [ORIGIN_M + row * step_z for row in range(height)]

    land: list[float] = []
    for z in zs:
        for x in xs:
            angle = math.atan2(z, x)
            coast = (465.0 + 24.0 * math.sin(3 * angle + 1) + 16.0 * math.sin(5 * angle)
                     + 9.0 * math.sin(9 * angle + 2))
            inland = _smoothstep((coast - math.hypot(x, z)) / 40.0)
            rolling = (3.5 + 1.3 * math.sin(x / 23.0 + phases[0]) * math.cos(z / 29.0 + phases[1])
                       + 0.8 * math.sin((x + z) / 17.0 + phases[2]))
            land.append(OCEAN_FLOOR_M + inland * (rolling - OCEAN_FLOOR_M))

    def apply(low_x, high_x, low_z, high_z, change) -> None:
        for row in range(max(0, int((low_z - ORIGIN_M) / step_z)),
                         min(height, int((high_z - ORIGIN_M) / step_z) + 2)):
            for column in range(max(0, int((low_x - ORIGIN_M) / step_x)),
                                min(width, int((high_x - ORIGIN_M) / step_x) + 2)):
                i = row * width + column
                land[i] = change(xs[column], zs[row], land[i])

    for cx, cz, top, radius in HILLS:
        def hill(x, z, ground, cx=cx, cz=cz, top=top, radius=radius):
            # Rough flanks, fading out completely at the radius.
            share = _smoothstep(1.0 - math.hypot(x - cx, z - cz) / radius)
            rough = 1.0 + 0.08 * math.sin(x / 9.0 + phases[3]) * math.sin(z / 11.0 + phases[4])
            return ground + max(0.0, top - 3.5) * share * rough
        apply(cx - radius, cx + radius, cz - radius, cz + radius, hill)

    for points, half in WATERS:
        def water(x, z, ground, points=points, half=half):
            distance = min(_segment_distance(x, z, a, b) for a, b in zip(points, points[1:]))
            share = _smoothstep((half - distance) / 10.0)
            return ground + (min(ground, -4.0) - ground) * share
        apply(min(p[0] for p in points) - half, max(p[0] for p in points) + half,
              min(p[1] for p in points) - half, max(p[1] for p in points) + half, water)

    # Rock goes on after the water, so stacks and walls can rise out of it.
    for cx, cz, top, radius, slope in MESAS:
        def mesa(x, z, ground, cx=cx, cz=cz, top=top, radius=radius, slope=slope):
            edge = radius + 1.5 * math.sin(x / 5.0 + phases[5]) + 1.5 * math.sin(z / 6.0 + phases[6])
            share = _smoothstep((edge + slope - math.hypot(x - cx, z - cz)) / slope)
            return max(ground, ground + (top - ground) * share)
        reach = radius + slope + 3.0
        apply(cx - reach, cx + reach, cz - reach, cz + reach, mesa)

    for a, b, crest in wall_segments():
        def wall(x, z, ground, a=a, b=b, crest=crest):
            share = _smoothstep((WALL_HALF_WIDTH - _segment_distance(x, z, a, b)) / 6.0)
            jagged = crest + 1.2 * math.sin((x - z) / 4.0 + phases[7])
            return max(ground, ground + (jagged - ground) * share)
        apply(min(a[0], b[0]) - WALL_HALF_WIDTH, max(a[0], b[0]) + WALL_HALF_WIDTH,
              min(a[1], b[1]) - WALL_HALF_WIDTH, max(a[1], b[1]) + WALL_HALF_WIDTH, wall)

    return land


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
    """Dark seabed, sand by the water, rock where steep or high, grass elsewhere."""
    metres = [(value / 65535.0 - sea_level) * vertical_range for value in samples]
    run_x = 2.0 * world_size / (width - 1)
    run_z = 2.0 * world_size / (height - 1)
    colors = []
    for row in range(height):
        up, down = max(row - 1, 0) * width, min(row + 1, height - 1) * width
        for column in range(width):
            here = metres[row * width + column]
            slope = math.hypot(
                (metres[row * width + min(column + 1, width - 1)]
                 - metres[row * width + max(column - 1, 0)]) / run_x,
                (metres[down + column] - metres[up + column]) / run_z)
            color = GRASS
            if here < -2.5:
                color = SEABED
            elif here > 36.0:
                color = PEAK
            elif slope > 0.7:
                color = ROCK
            elif here < 1.6:
                color = SAND
            colors.append(color)
    return colors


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
