#!/usr/bin/env python3
"""Generate a deterministic, stylized island heightfield and review previews."""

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
DEFAULT_WIDTH = 257
DEFAULT_HEIGHT = 257
DEFAULT_WORLD_SIZE = 2048.0
DEFAULT_VERTICAL_RANGE = 160.0
DEFAULT_SEA_LEVEL = 0.20
DEFAULT_OCEAN_FLOOR = 0.04


def _clamp(value: float, low: float = 0.0, high: float = 1.0) -> float:
    return max(low, min(high, value))


def _smoothstep(value: float) -> float:
    value = _clamp(value)
    return value * value * (3.0 - 2.0 * value)


def _gaussian(x: float, y: float, cx: float, cy: float, sx: float, sy: float) -> float:
    return math.exp(-(((x - cx) / sx) ** 2 + ((y - cy) / sy) ** 2) * 0.5)


def generate_samples(
    width: int,
    height: int,
    seed: int,
    sea_level: float = DEFAULT_SEA_LEVEL,
) -> list[int]:
    """Return row-major unsigned 16-bit samples; sea level is an absolute normalized value."""
    if width < 3 or height < 3:
        raise ValueError("width and height must both be at least 3")
    if not 0.0 < sea_level < 1.0:
        raise ValueError("sea_level must be between 0 and 1")

    if DEFAULT_OCEAN_FLOOR >= sea_level:
        raise ValueError("ocean floor must be below sea level")

    rng = random.Random(seed)
    phases = [rng.uniform(-math.pi, math.pi) for _ in range(6)]
    samples: list[int] = []

    for row in range(height):
        y = (row / (height - 1)) * 2.0 - 1.0
        for column in range(width):
            x = (column / (width - 1)) * 2.0 - 1.0

            # A slightly tilted ellipse gives the coastline a less geometric silhouette.
            island_x = x * 0.94 + y * 0.13
            island_y = y * 1.02 - x * 0.08
            radius = math.sqrt(island_x * island_x + island_y * island_y)
            coast = _smoothstep((0.99 - radius) / 0.25)

            # Broad, overlapping hills create varied lowlands instead of a flat shelf.
            rolling = (
                0.48
                + 0.17 * math.sin(4.4 * x + phases[0]) * math.cos(3.8 * y + phases[1])
                + 0.12 * math.sin(8.1 * (x + y) + phases[2])
                + 0.08 * math.cos(11.0 * (x - y) + phases[3])
                + 0.05 * math.sin(15.0 * x + 2.0 * y + phases[4])
            )
            rolling = _clamp(rolling)

            # A winding backbone plus several offset spurs makes a broken,
            # readable ridgeline rather than one isolated central mountain.
            backbone_y = 0.10 * math.sin(3.4 * x + phases[4]) - 0.08
            backbone = math.exp(-((y - backbone_y) / 0.105) ** 2)
            backbone *= math.exp(-((x + 0.08) / 0.72) ** 4)
            spur_a = math.exp(-((x - (0.08 + 0.10 * math.sin(4.0 * y))) / 0.085) ** 2)
            spur_a *= math.exp(-((y + 0.05) / 0.52) ** 4)
            spur_b = math.exp(-((y - (0.30 - 0.12 * x)) / 0.075) ** 2)
            spur_b *= math.exp(-((x - 0.30) / 0.48) ** 4)
            ridge = 0.30 * backbone + 0.17 * spur_a + 0.13 * spur_b

            # Multiple distinct summits with different footprints and heights.
            peaks = (
                0.34 * _gaussian(x, y, -0.34, -0.22, 0.13, 0.16)
                + 0.28 * _gaussian(x, y, -0.02, 0.02, 0.12, 0.13)
                + 0.24 * _gaussian(x, y, 0.30, -0.20, 0.14, 0.12)
                + 0.20 * _gaussian(x, y, 0.34, 0.30, 0.12, 0.15)
                + 0.17 * _gaussian(x, y, -0.43, 0.30, 0.12, 0.13)
            )
            valley = 0.10 * _gaussian(x, y, 0.10, 0.18, 0.20, 0.12)
            lake_basin = 0.13 * _gaussian(x, y, 0.48, 0.02, 0.11, 0.10)

            land_elevation = 0.025 + 0.16 * rolling + ridge + peaks - valley - lake_basin
            # The terrain continues below sea level outside the island. This is
            # important: a flat heightfield exactly at sea level would overlap
            # the ocean mesh and could hide it or z-fight along the horizon.
            normalized = DEFAULT_OCEAN_FLOOR + coast * (sea_level + land_elevation - DEFAULT_OCEAN_FLOOR)
            normalized = _clamp(normalized, 0.0, 0.98)
            samples.append(int(round(normalized * 65535.0)))

    return samples


def _write_previews(
    samples: list[int], width: int, height: int, output: Path, sea_level: float
) -> None:
    raw = struct.pack(f"<{len(samples)}H", *samples)
    # Pillow does not automatically scale 16-bit samples when converting I;16 to L;
    # that conversion saturated this preview to white. Explicitly map the high byte
    # of each unsigned 16-bit sample into the 8-bit review image.
    grayscale = Image.new("L", (width, height))
    grayscale.putdata([value >> 8 for value in samples])
    grayscale.save(output / "elevation.png", optimize=True)

    sea = int(round(sea_level * 65535.0))
    pixels: list[tuple[int, int, int]] = []
    for value in samples:
        if value <= sea + 120:
            pixels.append((36, 103, 145))
        else:
            elevation = (value - sea) / max(1, 65535 - sea)
            if elevation < 0.10:
                pixels.append((211, 194, 139))  # beach shelf
            elif elevation < 0.34:
                pixels.append((105, 151, 91))   # lowland
            elif elevation < 0.62:
                pixels.append((76, 119, 76))    # upland
            else:
                pixels.append((132, 130, 119))  # high ridge
    color = Image.new("RGB", (width, height))
    color.putdata(pixels)
    color.save(output / "island_preview.png", optimize=True)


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
    samples = generate_samples(width, height, seed, sea_level)
    raw = struct.pack(f"<{len(samples)}H", *samples)
    (output_dir / "heightmap.r16").write_bytes(raw)

    metadata: dict[str, Any] = {
        "schema_version": 1,
        "generator": "tools/island_terrain/generate.py",
        "seed": seed,
        "format": "R16 unsigned 16-bit little-endian, row-major",
        "dimensions": {"width": width, "height": height},
        "horizontal_world_size_m": {"x": world_size, "z": world_size},
        "vertical_range_m": vertical_range,
        "sea_level_normalized": sea_level,
        "ocean_floor_normalized": DEFAULT_OCEAN_FLOOR,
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
    _write_previews(samples, width, height, output_dir, sea_level)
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
    with Image.open(output_dir / "island_preview.png") as image:
        if image.size != (width, height):
            raise ValueError("island_preview.png dimensions do not match heightmap")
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
