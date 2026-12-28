"""Bring painted masters into the app: crop, encode, cut out, register.

    python tools/art/import_living.py F:/HandyDev/sonv-living

Reads <folder>/out/*.png and <folder>/prompts-*.json. Places (`tall_*`) become
1024x1536 WebP in assets/art/tall/; cut-outs (`cut_*`) lose their black ground.
Masters go to content/artwork_sources/. Every new row starts as `pending`: only
the owner approves a picture.
"""
import datetime
import hashlib
import json
import pathlib
import shutil
import sys

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
REGISTRY = ROOT / "assets/registry/art.json"

# Painted name -> name in the app, where they differ.
TALL = {
    "world": "rain_observatory",
    "piano": "aria_studio",
    "breathe": "ritual_breathe",
    "focus": "ritual_focus",
    "noise_white": "pack_noise_white",
    "noise_pink": "pack_noise_pink",
    "noise_brown": "pack_noise_brown",
}
# Painted name -> (name in the app, longest side in pixels).
CUT = {
    "moon": ("moon", 512),
    "petal_outer": ("lotus_outer", 512),
    "petal_inner": ("lotus_inner", 512),
    "flower_heart": ("lotus_heart", 256),
    "lily_leaf": ("lotus_leaf", 512),
    "candle": ("candle", 900),
    "flame": ("flame", 512),
    "empty_favorites": ("empty-favorites", 480),
    "empty_mixes": ("empty-mixes", 480),
    "empty_search": ("empty-search", 480),
}


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def place(source, target):
    image = Image.open(source).convert("RGB")
    w, h = image.size
    if w * 3 > h * 2:
        side = (w - h * 2 // 3) // 2
        image = image.crop((side, 0, w - side, h))
    else:
        cut = h - w * 3 // 2
        image = image.crop((0, cut // 2, w, h - (cut - cut // 2)))
    image.resize((1024, 1536), Image.LANCZOS).save(target, quality=84, method=6)
    return "Centre crop to 2:3, scaled to 1024x1536 and encoded as WebP at quality 84."


def cutout(source, target, size, light):
    pixels = np.asarray(Image.open(source).convert("RGB")).astype(np.float32) / 255
    peak = pixels.max(axis=2)
    if light:
        # A flame is light: how bright it is says how solid it is.
        alpha = np.clip(peak * 1.05, 0, 1)
    else:
        # An object is solid inside its outline, also where it is dark.
        from PIL import ImageDraw, ImageFilter

        solid = Image.fromarray(((peak > .045) * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5))
        ground = Image.new("L", (solid.width + 2, solid.height + 2), 0)
        ground.paste(solid, (1, 1))
        ImageDraw.floodfill(ground, (0, 0), 128)
        inside = np.asarray(ground)[1:-1, 1:-1] != 128
        mask = Image.fromarray((inside * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))
        alpha = np.asarray(mask.filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32) / 255
    # The black ground is taken out of the soft edges, or they would be sooty.
    colour = np.where(alpha[..., None] > .02, pixels / np.maximum(alpha[..., None], .02), 0).clip(0, 1) if light else pixels
    image = Image.fromarray((np.dstack([colour, alpha]) * 255).round().astype(np.uint8), "RGBA")
    box = Image.fromarray(((alpha > .03) * 255).astype(np.uint8)).getbbox()
    image = image.crop(box)
    image.thumbnail((size, size), Image.LANCZOS)
    image.save(target, quality=90, method=6)
    return f"Black ground removed, trimmed, scaled to at most {size} px and encoded as WebP at quality 90."


def main(folder):
    prompts = {}
    for file in folder.rglob("prompts-*.json"):
        prompts.update(json.loads(file.read_text(encoding="utf-8")))
    registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
    rows = {row["file"]: row for row in registry["assets"]}
    today = datetime.date.today().isoformat()
    masters = ROOT / "content/artwork_sources"
    (ROOT / "assets/art/tall").mkdir(exist_ok=True)
    # An empty folder in pubspec.yaml breaks the build, so it is named only now.
    pubspec = ROOT / "pubspec.yaml"
    text = pubspec.read_text(encoding="utf-8")
    if "assets/art/tall/" not in text:
        text = text.replace("    - assets/art/maps/\n", "    - assets/art/maps/\n    - assets/art/tall/\n")
        pubspec.write_text(text, encoding="utf-8")
    done = 0
    for source in sorted((folder / "out").glob("*.png")):
        kind, name = source.stem.split("_", 1)
        if kind == "tall":
            name = TALL.get(name, name)
            target = ROOT / f"assets/art/tall/{name}.webp"
            master, ident = masters / f"tall_{name}.png", f"tall.{name}"
            how = place(source, target)
        elif kind == "cut" and name in CUT:
            name, size = CUT[name]
            target = ROOT / f"assets/art/{name}.webp"
            master, ident = masters / f"{name}.png", f"cut.{name}"
            how = cutout(source, target, size, light=name == "flame")
        else:
            print("skipped", source.name)
            continue
        if source.stem not in prompts:
            sys.exit(f"no prompt recorded for {source.stem}")
        shutil.copyfile(source, master)
        path = target.relative_to(ROOT).as_posix()
        rows[path] = {
            "id": rows[path]["id"] if path in rows else f"{ident.replace('_', '-')}.art",
            "title": name.replace("_", " ").replace("-", " ").capitalize(),
            "kind": "art",
            "category": "Living scenes" if kind == "tall" else "Painted figures",
            "subcategory": "Tall painting" if kind == "tall" else "Cut-out",
            "file": path,
            "originalFile": master.relative_to(ROOT).as_posix(),
            "originalSha256": sha(master),
            "sha256": sha(target),
            "sourceType": "AI-generated",
            "sourceUrl": None,
            "author": "Sonvella / Codex",
            "license": "LicenseRef-Sonvella-Original",
            "licenseEvidence": "content/provenance/visual-production.md",
            "commercialUse": "pending",
            "redistribution": "pending",
            "licenseReview": "pending",
            "attributionRequired": False,
            "attribution": None,
            "acquired": today,
            "verified": None,
            "modifications": [how],
            "model": "OpenAI Image Generation (image_gen; exact model version not disclosed)",
            "version": None,
            "prompt": prompts[source.stem],
            "seed": None,
            "qualityReview": "pending",
            "reviewer": "Owner review pending",
            "restrictions": ["Publisher review pending before commercial distribution."],
            "placeholder": False,
        }
        done += 1
    registry["assets"] = list(rows.values())
    REGISTRY.write_text(json.dumps(registry, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{done} pictures registered as pending")


if __name__ == "__main__":
    main(pathlib.Path(sys.argv[1]))
