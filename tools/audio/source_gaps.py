"""Report source coverage against the master catalog's individual subcategories."""

import argparse
from collections import Counter
from hashlib import sha256
import json
import re

from source_manifest import FAMILY_TARGETS, MANIFEST, ROOT


TARGETS = {
    "natural": {
        "rain": 30, "thunder-storm": 15, "ocean-water": 25, "forest-jungle": 25,
        "birds-animals": 25, "wind-weather": 20, "earth-seasons": 10,
    },
    "cozy": {
        "fireplace": 15, "cafe": 15, "library": 10, "home": 15,
        "transportation": 15, "city-night": 15, "machines-fans": 15,
    },
    "immersive": {
        "medieval": 20, "high-fantasy": 20, "dark-fantasy": 15,
        "science-fiction": 20, "cyberpunk": 15, "mythology": 10,
    },
    "noise-frequency": {
        "white": 10, "pink": 10, "brown": 10, "green-style": 10,
        "blue-violet": 10, "binaural": 15, "isochronic": 5, "ambient-frequency": 10,
    },
    "asmr": {
        "tapping": 10, "brushing": 10, "scratching": 10, "paper-books": 10,
        "fabric": 10, "water-drops": 10, "soft-mechanical": 10,
    },
    "music": {
        "ambient": 15, "lo-fi": 15, "soft-piano": 10, "cinematic-ambient": 10,
        "medieval-celtic": 10, "fantasy-rpg": 10, "space": 10, "synthwave": 5,
        "zen": 5, "acoustic-jazz": 5, "dreamscape": 5,
    },
}
ALIASES = {
    "ocean-surf": "ocean-water",
    "evening-birds": "birds-animals",
    "forest-brook": "forest-jungle",
    "thunderstorm": "thunder-storm",
    "recorded-wind": "wind-weather",
    "recorded-rain": "rain",
    "recorded-rain-on-a-roof-and-gutter": "rain",
    "wood-burning-fireplace": "fireplace",
    "apartment-tone": "home",
    "clock-and-house-tone": "home",
    "ventilation": "machines-fans",
    "captain-log-atmosphere": "science-fiction",
    "containment-room-atmosphere": "science-fiction",
    "control-room": "science-fiction",
    "dark-science-fiction-atmosphere": "science-fiction",
    "unsettling-sci-fi-atmosphere": "science-fiction",
    "cyberpunk-city": "cyberpunk",
    "dark-cavern": "dark-fantasy",
    "dungeon": "dark-fantasy",
    "swamp-ambience": "dark-fantasy",
    "enchanted-forest-ambience-candidate": "high-fantasy",
    "steampunk-boiler": "medieval",
    "piano": "soft-piano",
    "solo-classical-piano": "soft-piano",
    "cinematic": "cinematic-ambient",
}
REPORT = ROOT / "docs/evidence/source-gap-coverage.json"


def coverage():
    totals = {family: sum(subcategories.values()) for family, subcategories in TARGETS.items()}
    if totals != FAMILY_TARGETS:
        raise ValueError("Source coverage totals differ from the master catalog")
    manifest = MANIFEST.read_bytes()
    source = json.loads(manifest)
    candidates, previews, comparisons, unmapped = Counter(), Counter(), Counter(), Counter()
    for row in source["files"]:
        family = row["family"]
        role = row["reviewRole"]
        subcategory = re.sub(r"[^a-z0-9]+", "-", row["subcategory"].casefold()).strip("-")
        if family == "music" and subcategory == "medieval":
            subcategory = "medieval-celtic"
        subcategory = ALIASES.get(subcategory, subcategory)
        key = family, subcategory
        if subcategory not in TARGETS[family]:
            unmapped[key] += 1
            continue
        duration = row.get("seconds")
        short_scene = family == "immersive" and (
            role in {"short scene event", "scene event"} or (duration is not None and duration < 25)
        )
        if role in {"source comparison", "decoder comparison"} or row.get("sameDecodedAudioAs") or short_scene:
            comparisons[key] += 1
            continue
        candidates[key] += 1
        if role == "source evaluation (preview encoding)":
            previews[key] += 1

    families = {}
    for family, groups in TARGETS.items():
        families[family] = {}
        for subcategory, target in groups.items():
            key = family, subcategory
            candidates_count = candidates[key]
            families[family][subcategory] = {
                "target": target,
                "sourceFilesForEvaluation": candidates_count,
                "providerPreviewFiles": previews[key],
                "comparisonOrSceneEventFiles": comparisons[key],
                "unfilledSourceSlots": target if family == "music" else max(0, target - candidates_count),
            }
    return {
        "inventory": MANIFEST.relative_to(ROOT).as_posix(),
        "inventorySha256": sha256(manifest).hexdigest(),
        "filesInArchive": source["filesCount"],
        "criterion": "Candidate coverage for audition. Counts exclude known comparisons, aliases and short immersive effects. All music files are external references.",
        "publisherApproved": source["publisherApproved"],
        "families": families,
        "unmappedArchiveFiles": [
            {"family": family, "subcategory": subcategory, "files": count}
            for (family, subcategory), count in sorted(unmapped.items())
        ],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Check that the stored report matches this inventory.")
    args = parser.parse_args()
    data = coverage()
    if args.check:
        if json.loads(REPORT.read_bytes()) != data:
            raise SystemExit("The gap report is stale. Rebuild it from the current source manifest.")
    else:
        REPORT.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    for family, entries in data["families"].items():
        gaps = {key: row["unfilledSourceSlots"] for key, row in entries.items() if row["unfilledSourceSlots"]}
        print(f"{family}: {gaps or 'source slots covered'}")


if __name__ == "__main__":
    main()
