"""Regression checks for real candidate assets and release gates. Python stdlib."""
import copy
import hashlib
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from zipfile import ZipFile

from pack import build
from validate import ROOT, collect, validate_entry


class ProductionChecks(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.assets = json.loads((ROOT / "assets/registry/audio.json").read_text(encoding="utf-8"))["assets"]

    def test_audio_assets_match_source_and_frames(self):
        self.assertGreater(len(self.assets), 0)
        for entry in self.assets:
            validate_entry(ROOT, entry, False)
            if entry["qualityReview"] == "pending" or entry["licenseReview"] == "pending":
                with self.assertRaisesRegex(ValueError, "Release requires"):
                    validate_entry(ROOT, entry, True)

    def test_gates(self):
        changes = [
            ("commercialUse", "denied"), ("redistribution", "pending"), ("qualityReview", "rejected"),
            ("licenseReview", "pending"), ("placeholder", True), ("verified", None),
            ("license", "CC-BY-NC-4.0"), ("attributionRequired", True),
            ("sha256", "0" * 64), ("originalSha256", "1" * 64), ("licenseEvidence", "../elsewhere"),
            ("sourceType", "Original environmental synthesis"), ("mediaUrl", ""),
        ]
        # An in-memory hypothetical approval establishes each independent gate.
        clean = {**self.assets[0], "commercialUse": "verified", "redistribution": "verified",
                 "qualityReview": "approved", "licenseReview": "approved", "verified": "2026-11-26"}
        for key, value in changes:
            with self.subTest(key=key), self.assertRaises((ValueError, OSError)):
                validate_entry(ROOT, {**clean, key: value}, True)

    def test_metadata_and_loop_bounds(self):
        entry = copy.deepcopy(self.assets[0])
        entry["analysis"]["frames"] += 1
        with self.assertRaisesRegex(ValueError, "metadata"):
            validate_entry(ROOT, entry, False)
        entry = copy.deepcopy(self.assets[0])
        entry["loop"]["endFrameExclusive"] += 1
        with self.assertRaisesRegex(ValueError, "Loop outside"):
            validate_entry(ROOT, entry, False)

    def test_unregistered_asset_is_flagged(self):
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "assets/newpack").mkdir(parents=True)
            (root / "assets/newpack/rogue.bin").write_bytes(b"unregistered")
            _, issues = collect(root, False)
            self.assertTrue(any("Unregistered bundle asset" in e for e in issues))

    def test_reproducible_pack_and_non_destructive_failure(self):
        with TemporaryDirectory() as tmp:
            output = Path(tmp) / "review.zip"
            build(ROOT, output, True)
            with output.open("rb") as f:
                before = hashlib.file_digest(f, "sha256").hexdigest()
            with ZipFile(output) as bundle:
                meta = json.loads(bundle.read("manifest.json"))
                self.assertEqual(meta["edition"], "development")
                self.assertEqual(len(meta["assets"]), len(self.assets))
                self.assertTrue(all("production_" not in name for name in bundle.namelist()))
            build(ROOT, output, True)
            with output.open("rb") as f:
                self.assertEqual(before, hashlib.file_digest(f, "sha256").hexdigest())
            if any(e["qualityReview"] != "approved" or e["licenseReview"] != "approved" for e in self.assets):
                with self.assertRaises(ValueError):
                    build(ROOT, output, False)
                with output.open("rb") as f:
                    self.assertEqual(before, hashlib.file_digest(f, "sha256").hexdigest())


if __name__ == "__main__":
    unittest.main()
