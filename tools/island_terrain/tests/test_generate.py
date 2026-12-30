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

    def test_different_seed_changes_heightfield(self):
        self.assertNotEqual(generate_samples(65, 65, 1), generate_samples(65, 65, 2))

    def test_outputs_have_consistent_dimensions_and_metadata(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory)
            metadata = generate(output, seed=77, width=65, height=49)
            self.assertEqual(validate_outputs(output), metadata)
            self.assertEqual((output / "heightmap.r16").stat().st_size, 65 * 49 * 2)
            self.assertEqual(metadata["dimensions"], {"width": 65, "height": 49})
            for name in ("elevation.png", "island_preview.png"):
                with Image.open(output / name) as preview:
                    self.assertEqual(preview.size, (65, 49))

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
