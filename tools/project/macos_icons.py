"""Render the existing Sonvella mark for the macOS target and register each export."""
import json

from PIL import Image

from visuals import ROOT, entry, mark


def main():
    source = "tools/project/visuals.py"
    folder = ROOT / "macos/Runner/Assets.xcassets/AppIcon.appiconset"
    registry = ROOT / "assets/registry/macos_art.json"
    previous = {}
    if registry.is_file():
        previous = {row["file"]: row for row in json.loads(registry.read_bytes())["assets"]}

    icon = mark()
    rows = []
    for size in (16, 32, 64, 128, 256, 512, 1024):
        path = folder / f"app_icon_{size}.png"
        icon.resize((size, size), Image.Resampling.LANCZOS).save(path)
        relative = path.relative_to(ROOT).as_posix()
        row = entry(relative, source, "icon", "Observatory mark", [f"macOS app icon, {size} pixels."])
        prior = previous.get(relative)
        if prior and prior["sha256"] == row["sha256"] and prior["originalSha256"] == row["originalSha256"]:
            row = prior
        rows.append(row)
    registry.write_text(json.dumps({"schemaVersion": 1, "assets": rows}, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
