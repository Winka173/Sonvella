"""Regression tests for deterministic native asset-pack builds and policy gates."""

from copy import deepcopy
from hashlib import sha256
import json
from pathlib import Path
import tempfile
import unittest

from content_release import DEVELOPMENT, canonical, catalog_for, materialize, optimize, report_for


class StorePackTests(unittest.TestCase):
    def test_catalog_and_artifacts(self):
        catalog, sources = catalog_for(DEVELOPMENT, True)
        with tempfile.TemporaryDirectory() as temporary:
            output = Path(temporary)
            first = materialize(output, catalog, sources, None)
            second = materialize(output, catalog, sources, None)
            self.assertEqual(first, second)
            base = first / "android/base/sonvella/catalog.json"
            self.assertEqual(base.read_bytes(), canonical(catalog))
            self.assertEqual((first / "apple/base/store-catalog.json").read_bytes(), base.read_bytes())
            for row in catalog["assets"]:
                pack = next(pack for pack in catalog["packs"] if pack["id"] == row["pack"])
                path = f"sonvella/audio/{row['sha256']}.wav"
                android = first / "android/packs" / pack["android"] / "src/main/assets" / path
                apple = first / "apple/packs" / pack["apple"]
                self.assertEqual(sha256(android.read_bytes()).hexdigest(), row["sha256"])
                self.assertEqual(android.read_bytes(), (apple / path).read_bytes())
                manifest = json.loads((apple / "Manifest.json").read_bytes())
                self.assertEqual(manifest["fileSelectors"], [{"file": path}])
                self.assertEqual(manifest["downloadPolicy"], {"onDemand": {}})
            self.assertEqual(report_for(catalog, catalog)["estimatedChangedPackBytes"], 0)

    def test_starter_or_pending_asset_is_rejected_for_store(self):
        # Store packs take only approved audio registered under content/distribution/.
        with self.assertRaisesRegex(ValueError, "Release requires|content/distribution"):
            catalog_for(DEVELOPMENT, False)

    def test_dependency_and_duplicate_guards(self):
        plan = deepcopy(DEVELOPMENT)
        plan["packs"][0]["dependencies"] = ["rain_window"]
        with self.assertRaisesRegex(ValueError, "cycle"):
            catalog_for(plan, True)
        plan["packs"][0]["dependencies"] = ["missing"]
        with self.assertRaisesRegex(ValueError, "Unknown"):
            catalog_for(plan, True)
        plan["packs"][0]["dependencies"] = []
        plan["packs"][1]["assets"] = ["rain_terrace"]
        with self.assertRaisesRegex(ValueError, "Repeated logical"):
            catalog_for(plan, True)

    def test_optimizer_scale_stability_and_capacity(self):
        for count in (600, 1000, 2500, 5000, 10000, 20000):
            with self.subTest(assets=count):
                rows = [{"id": f"sample{n:05}", "bytes": 25000, "category": "Audio",
                         "subcategory": f"Group {n % 8}"} for n in range(count)]
                first = optimize(rows, 9_000_000)
                self.assertEqual(first, optimize(reversed(rows), 9_000_000))
                assignments = {item: pack["id"] for pack in first for item in pack["assets"]}
                self.assertEqual(len(assignments), count)
                previous = {"assets": [{"id": item, "pack": pack} for item, pack in assignments.items()]}
                newer = optimize([*rows, {**rows[0], "id": "inserted"}], 9_000_000, previous)
                self.assertEqual({item: pack["id"] for pack in newer for item in pack["assets"] if item != "inserted"}, assignments)
        with self.assertRaisesRegex(ValueError, "100-pack"):
            optimize(rows[:101], 25000)

    def test_optional_apple_catalog_pack(self):
        catalog, sources = catalog_for({**DEVELOPMENT, "appleCatalogUpdates": True}, True)
        with tempfile.TemporaryDirectory() as temporary:
            output = materialize(Path(temporary), catalog, sources, None)
            pack = output / "apple/packs/sonvella-catalog"
            self.assertEqual((pack / "sonvella/catalog.json").read_bytes(), canonical(catalog))
            self.assertEqual(report_for(catalog)["appleRemainingPackSlots"], 197)


if __name__ == "__main__":
    unittest.main()
