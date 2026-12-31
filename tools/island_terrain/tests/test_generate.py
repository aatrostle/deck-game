import json
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from generate import generate, generate_samples, validate_outputs  # noqa: E402


class IslandGeneratorTests(unittest.TestCase):
    def test_same_inputs_reproduce_identical_samples(self):
        first = generate_samples(65, 65, 12345)
        second = generate_samples(65, 65, 12345)
        self.assertEqual(first, second)

    def test_same_inputs_reproduce_identical_raw_files(self):
        with tempfile.TemporaryDirectory() as first_dir, tempfile.TemporaryDirectory() as second_dir:
            generate(Path(first_dir), seed=2468, width=65, height=65)
            generate(Path(second_dir), seed=2468, width=65, height=65)
            self.assertEqual(
                (Path(first_dir) / "heightmap.r16").read_bytes(),
                (Path(second_dir) / "heightmap.r16").read_bytes(),
            )

    def test_different_seed_changes_heightfield(self):
        self.assertNotEqual(generate_samples(65, 65, 1), generate_samples(65, 65, 2))

    def test_ocean_floor_is_below_sea_level_around_island(self):
        width = height = 65
        samples = generate_samples(width, height, 20261230)
        sea_level = int(0.20 * 65535)
        corner_samples = [samples[0], samples[width - 1], samples[-width], samples[-1]]
        self.assertTrue(all(sample < sea_level for sample in corner_samples))
        self.assertGreater(samples[(height // 2) * width + width // 2], sea_level)

    def test_island_has_multiple_distinct_summits(self):
        width = height = 65
        samples = generate_samples(width, height, 20261230)
        threshold = int(0.42 * 65535)
        summits = 0
        for row in range(1, height - 1):
            for column in range(1, width - 1):
                value = samples[row * width + column]
                if value < threshold:
                    continue
                neighbors = [
                    samples[(row + dy) * width + column + dx]
                    for dy in (-1, 0, 1)
                    for dx in (-1, 0, 1)
                    if dx != 0 or dy != 0
                ]
                if all(value > neighbor for neighbor in neighbors):
                    summits += 1
        self.assertGreaterEqual(summits, 3, "island should have several distinct local summits")

    def test_outputs_have_consistent_dimensions_and_metadata(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory)
            metadata = generate(output, seed=77, width=65, height=49)
            self.assertEqual(validate_outputs(output), metadata)
            self.assertEqual((output / "heightmap.r16").stat().st_size, 65 * 49 * 2)
            self.assertEqual(metadata["dimensions"], {"width": 65, "height": 49})
            self.assertLess(metadata["ocean_floor_normalized"], metadata["sea_level_normalized"])
            for name in ("elevation.png", "island_preview.png"):
                with Image.open(output / name) as preview:
                    self.assertEqual(preview.size, (65, 49))
            with Image.open(output / "elevation.png") as preview:
                self.assertEqual(preview.mode, "L")
                minimum, maximum = preview.getextrema()
                self.assertLess(minimum, maximum, "grayscale preview must not be a solid color")
                expected = [sample >> 8 for sample in generate_samples(65, 49, 77)]
                self.assertEqual(list(preview.getdata()), expected)

    def test_validator_rejects_truncated_heightmap(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory)
            generate(output, width=33, height=33)
            (output / "heightmap.r16").write_bytes(b"short")
            with self.assertRaisesRegex(ValueError, "byte length"):
                validate_outputs(output)

    def test_metadata_is_valid_json(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory)
            generate(output, width=33, height=33)
            parsed = json.loads((output / "metadata.json").read_text())
            self.assertEqual(parsed["format"], "R16 unsigned 16-bit little-endian, row-major")


if __name__ == "__main__":
    unittest.main()
