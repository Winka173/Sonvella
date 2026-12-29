"""Maps that tell the living painting where things move.

    python tools/art/scene_maps.py            # write assets/art/maps/*.webp
    python tools/art/scene_maps.py --look DIR # paintings with their map laid over

Red: open air (rain, snow and mist show here) or, in a room, the window's
glass. Green: water and wet stone (shimmer, rings). Blue: grass and leaves that
lean with the wind. Areas are polygons in percent of the picture, drawn by eye
over each painting and softened. A map is no artwork: it is never shown.
"""
import argparse
import datetime
import hashlib
import json
import pathlib

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[2]
ART = ROOT / "assets/art"
OUT = ART / "maps"

ALL = [(0, 0), (100, 0), (100, 100), (0, 100)]


def below(y, left=0, right=100):
    return [(left, y), (right, y), (right, 100), (left, 100)]


# name: (red, green, blue), each a list of (polygon, value 0..1) drawn in order.
WIDE = {
    "rain_observatory": (
        [(ALL, 1), ([(50, 45), (78, 40), (78, 74), (50, 78)], .45)],
        [([(31, 75), (72, 74), (70, 84), (40, 82), (31, 80)], .9), ([(70, 84), (82, 80), (76, 100), (62, 100)], .5)],
        [([(0, 62), (34, 62), (34, 74), (0, 80)], .4), ([(20, 100), (45, 84), (68, 88), (66, 100)], .8),
         ([(74, 78), (100, 62), (100, 100), (78, 100)], .8), ([(82, 0), (100, 0), (100, 60), (84, 60)], .5)],
    ),
    "rain_outdoor": (
        [(ALL, 1)],
        [([(28, 82), (56, 82), (54, 92), (28, 90)], 1), ([(52, 90), (70, 88), (72, 100), (50, 100)], .6)],
        [([(0, 72), (45, 52), (62, 56), (100, 60), (100, 100), (72, 100), (60, 80), (30, 80), (0, 100)], .9),
         ([(70, 24), (100, 28), (100, 56), (70, 52)], .4)],
    ),
    "rain_terrace": (
        [(ALL, 1), ([(78, 6), (100, 0), (100, 66), (78, 60)], .12)],
        [([(0, 70), (72, 66), (100, 78), (100, 100), (0, 100)], .9)],
        [([(0, 0), (14, 0), (14, 48), (0, 50)], .5), ([(22, 30), (30, 30), (30, 50), (22, 50)], .4)],
    ),
    "rain_window": (
        [([(13.5, 0), (86.5, 0), (86.5, 86), (13.5, 86)], 1)],
        [([(12, 91), (88, 91), (88, 95), (12, 95)], .5)],
        [([(16, 42), (32, 44), (34, 84), (16, 84)], .3), ([(64, 40), (84, 20), (84, 84), (64, 84)], .3)],
    ),
    "rain_roof": (
        [([(45.5, 11), (69, 25), (59, 65), (33.5, 58)], 1)],
        [], [],
    ),
    "rain_gutter": (
        [(ALL, .9), ([(62, 0), (100, 0), (100, 100), (72, 100), (60, 40)], .25)],
        [([(18, 32), (72, 18), (76, 36), (50, 46), (20, 40)], .8)],
        [([(0, 40), (20, 30), (24, 100), (0, 100)], .3)],
    ),
    "rain_roof_gutter": (
        [(ALL, 1), ([(24, 48), (84, 46), (80, 84), (24, 86)], .25)],
        [([(0, 86), (74, 85), (84, 100), (0, 100)], .95)],
        [([(82, 0), (100, 0), (100, 90), (86, 80)], .7), ([(0, 38), (18, 46), (14, 70), (0, 70)], .3)],
    ),
    "wind_field": (
        [(ALL, 1)], [],
        [([(0, 60), (100, 54), (100, 100), (0, 100)], 1)],
    ),
    "aria_studio": (
        [([(53, 0), (93, 0), (93, 26), (80, 26), (66, 50), (53, 54)], 1)],
        [], [],
    ),
    "ritual_focus": (
        [([(18.5, 2), (85.5, 2), (85.5, 51), (54, 51), (53, 44), (61, 44), (57, 19), (43, 19), (39.5, 44), (47, 44), (46, 51), (18.5, 51)], 1)],
        [],
        [([(6, 4), (17, 4), (17, 48), (6, 46)], .35)],
    ),
    "ritual_breathe": ([], [], []),
    "ritual_journey": (
        [(ALL, 1), ([(42, 44), (66, 42), (66, 62), (42, 64)], .5)],
        [([(48, 66), (70, 66), (60, 82), (66, 100), (40, 100), (48, 84)], .5)],
        [([(0, 84), (30, 70), (46, 84), (38, 100), (0, 100)], .7), ([(66, 60), (100, 44), (100, 100), (66, 100)], .8)],
    ),
    "journey_approach": (
        [(ALL, 1), ([(18, 32), (84, 32), (84, 80), (18, 84)], .3)],
        [([(38, 84), (64, 82), (72, 100), (28, 100)], .8)],
        [([(0, 58), (20, 76), (32, 100), (0, 100)], .8), ([(80, 6), (100, 0), (100, 60), (74, 46)], .6),
         ([(64, 78), (100, 60), (100, 100), (72, 100)], .5)],
    ),
    "journey_dome": (
        [([(45, 0), (57, 0), (60.5, 37), (41, 38)], 1)],
        [], [([(12, 48), (20, 48), (20, 72), (12, 72)], .3)],
    ),
    "journey_clearing": (
        [(ALL, .8)],
        [([(38, 76), (58, 76), (56, 83), (36, 82)], .8)],
        [([(0, 70), (100, 66), (100, 100), (0, 100)], .8), ([(78, 30), (100, 40), (100, 68), (78, 68)], .4)],
    ),
    "scene_attic_rain": (
        [([(43, 30), (48.5, 31), (49, 40), (46, 50), (36, 49), (38, 40)], 1)],
        [], [],
    ),
    "scene_piano_window": (
        [([(51, 23.5), (58, 23.5), (58, 60), (53, 60), (51, 46)], 1)],
        [], [],
    ),
    "scene_winter_hearth": (
        [([(31.5, 41), (38.5, 41), (38.5, 55.5), (31.5, 55.5)], 1)],
        [], [],
    ),
    "scene_night_train": (
        [([(35.5, 37.5), (63.5, 37.5), (64, 55.5), (35.5, 55.5)], 1)],
        [([(35.5, 49), (64, 49), (64, 55.5), (35.5, 55.5)], .7)], [],
    ),
    "scene_closed_library": (
        [([(45.5, 49), (47, 44), (50, 42), (53, 44), (55, 49), (55, 68), (45, 68)], 1)],
        [], [],
    ),
    "scene_tavern_fire": (
        [([(60, 35), (65.5, 35), (65.5, 47.5), (60, 47.5)], 1)],
        [], [],
    ),
    "scene_starship_cabin": ([], [], []),
    "scene_neon_alley": (
        [(ALL, .55), ([(38, 0), (66, 0), (58, 60), (42, 60)], 1)],
        [([(0, 66), (40, 60), (60, 60), (100, 66), (100, 100), (0, 100)], 1)], [],
    ),
    "scene_anchored_boat": (
        [(ALL, .7)],
        [(below(51.5), 1), ([(38, 44), (61, 44), (61, 53), (40, 53)], 0)], [],
    ),
    "scene_storm_tent": (
        [(ALL, 1), ([(40, 46), (54, 42), (60, 59), (41, 59)], .5)],
        [],
        [([(0, 82), (38, 62), (62, 60), (100, 72), (100, 100), (0, 100)], .9)],
    ),
    "pack_noise_pink": ([], [(below(59), 1)], []),
    "pack_noise_brown": ([(ALL, .6)], [], [(below(62), .8)]),
}

# The tall paintings (assets/art/tall/).
TALL = {
    "rain_observatory": (
        [(ALL, 1), ([(33, 34), (68, 34), (68, 58), (33, 58)], .4)],
        [([(38, 60), (52, 60), (60, 72), (78, 86), (90, 100), (28, 100), (40, 80), (30, 66)], .8)],
        [([(0, 4), (20, 6), (22, 56), (0, 60)], .4), ([(76, 4), (96, 6), (100, 58), (76, 54)], .4),
         ([(0, 60), (28, 60), (42, 78), (28, 100), (0, 100)], .9), ([(60, 58), (100, 60), (100, 100), (86, 100), (62, 72)], .9)],
    ),
    "rain_outdoor": (
        [(ALL, 1)],
        [([(46, 57), (54, 57), (58, 74), (68, 84), (62, 88), (46, 84), (44, 68)], 1)],
        [([(0, 44), (48, 42), (46, 60), (44, 74), (56, 100), (0, 100)], 1), ([(54, 44), (100, 42), (100, 92), (72, 86), (58, 68)], .9)],
    ),
    "rain_terrace": (
        [(ALL, 1), ([(58, 0), (100, 0), (100, 62), (62, 58)], .15)],
        [([(14, 78), (46, 70), (100, 74), (100, 100), (0, 100), (0, 88)], .95)],
        [([(36, 10), (100, 8), (100, 26), (62, 26), (60, 44), (46, 34)], .7), ([(38, 48), (64, 42), (64, 58), (40, 58)], .5)],
    ),
    "rain_window": (
        [([(31, 18.5), (47.5, 18.5), (47.5, 65.5), (31, 65.5)], 1), ([(52, 18.5), (69.5, 18.5), (69.5, 65.5), (52, 65.5)], 1),
         ([(30, 28.5), (70, 28.5), (70, 30), (30, 30)], .1), ([(30, 41), (70, 41), (70, 42.3), (30, 42.3)], .1),
         ([(30, 53), (70, 53), (70, 54), (30, 54)], .1), ([(62, 60), (70, 60), (70, 66), (62, 66)], 0)],
        [], [([(31, 20), (40, 20), (40, 62), (31, 62)], .25), ([(59, 20), (69, 20), (69, 58), (59, 58)], .25)],
    ),
    "rain_roof": (
        [(ALL, 1), ([(45, 50), (55, 50), (55, 62), (45, 62)], .2)],
        [([(0, 26), (62, 27), (84, 58), (88, 66), (0, 78)], .55), ([(40, 42), (60, 42), (60, 62), (40, 62)], .1)],
        [([(34, 82), (62, 82), (62, 100), (34, 100)], .6), ([(8, 72), (20, 72), (22, 96), (6, 96)], .5)],
    ),
    "rain_gutter": (
        [(ALL, .9), ([(0, 0), (54, 0), (54, 14), (42, 28), (42, 58), (0, 60)], .2)],
        [([(32, 75), (50, 73), (69, 76), (68, 82), (50, 84), (33, 81)], 1)],
        [([(0, 56), (28, 44), (46, 60), (34, 74), (22, 86), (0, 88)], .7), ([(52, 58), (72, 42), (92, 62), (90, 78), (68, 74), (54, 70)], .8)],
    ),
    "rain_roof_gutter": (
        [([(0, 0), (100, 0), (100, 100), (52, 100), (78, 78), (74, 38), (33, 34), (32, 30), (88, 35), (0, 2)], 1),
         ([(33, 38), (67, 38), (67, 66), (33, 64)], 1)],
        [([(33, 60), (67, 60), (67, 66), (33, 66)], .8), ([(74, 58), (100, 58), (100, 72), (76, 70)], .9),
         ([(60, 88), (100, 74), (100, 100), (52, 100)], .8), ([(18, 74), (76, 76), (50, 96), (12, 92)], .5)],
        [([(34, 40), (54, 40), (54, 58), (34, 60)], .35), ([(80, 34), (100, 30), (100, 56), (80, 54)], .4), ([(2, 90), (20, 88), (20, 100), (2, 100)], .5)],
    ),
    "wind_field": (
        [(ALL, 1)], [],
        [([(0, 40), (46, 46), (100, 50), (100, 100), (0, 100)], 1), ([(32, 27), (68, 27), (68, 42), (32, 42)], .4)],
    ),
    "aria_studio": (
        [([(10, 18), (30, 19), (30, 53), (10, 53)], 1), ([(39, 20), (59.5, 20), (59.5, 40), (39, 47)], 1), ([(69, 19), (91, 18), (91, 53), (80, 53), (78, 44), (69, 42)], 1),
         ([(9, 35), (31, 35), (31, 37), (9, 37)], .1), ([(68, 35), (92, 35), (92, 37), (68, 37)], .1)],
        [], [],
    ),
    "ritual_breathe": (
        [(ALL, .5)],
        [([(0, 50), (100, 50), (100, 100), (0, 100)], .8)],
        [([(2, 46), (30, 46), (38, 80), (32, 100), (2, 100)], .8)],
    ),
    "journey_approach": (
        [(ALL, 1), ([(28, 22), (72, 22), (74, 58), (28, 58)], .35)],
        [([(38, 62), (64, 62), (72, 84), (80, 100), (22, 100), (28, 84)], .7)],
        [([(0, 60), (30, 58), (30, 82), (0, 92)], .8), ([(64, 52), (100, 48), (100, 86), (72, 76)], .8), ([(0, 0), (44, 0), (30, 14), (0, 16)], .4), ([(56, 0), (100, 0), (100, 18), (62, 14)], .4)],
    ),
    "scene_attic_rain": (
        [([(28, 10), (62, 9), (76, 30.5), (45, 30)], 1)], [], [],
    ),
    "scene_piano_window": (
        [([(44, 24), (48, 18.5), (57, 16.5), (66, 18.5), (71, 24), (71, 58), (52, 58), (44, 51)], 1), ([(43, 25), (72, 25), (72, 27.5), (43, 27.5)], .1)],
        [], [],
    ),
    "scene_winter_hearth": (
        [([(0, 40.5), (16, 40.5), (16, 59), (0, 59)], 1)], [], [],
    ),
    "scene_night_train": (
        [([(22, 24), (77, 23.5), (77, 31), (22, 31)], 1), ([(21, 33.5), (78, 33.5), (78, 51), (33, 51.5), (33, 43), (21, 43)], 1)],
        [([(34, 43), (78, 42.5), (77, 51), (34, 51.5)], .7)], [],
    ),
    "scene_closed_library": (
        [([(39, 34), (43, 29), (49, 28), (55, 29), (59, 34), (59, 60), (45, 60), (45, 54), (39, 53)], 1)], [], [],
    ),
    "scene_tavern_fire": (
        [([(0, 35.5), (16, 35.5), (16, 55), (0, 55)], 1)], [], [],
    ),
    "scene_starship_cabin": ([], [], []),
    "scene_neon_alley": (
        [(ALL, .5), ([(34, 0), (62, 0), (58, 56), (46, 56)], 1)],
        [([(44, 60), (62, 60), (74, 78), (92, 100), (10, 100), (30, 78)], 1)],
        [([(60, 52), (72, 52), (72, 68), (60, 68)], .3), ([(18, 52), (30, 52), (28, 76), (14, 78)], .3)],
    ),
    "scene_anchored_boat": (
        [(ALL, .7)],
        [([(0, 53), (100, 53), (100, 84), (60, 86), (0, 80)], 1), ([(25, 53), (76, 52), (74, 62), (28, 62)], 0)], [],
    ),
    "scene_storm_tent": (
        [(ALL, 1), ([(11, 47), (38, 46), (50, 59), (11, 57)], .5)], [],
        [([(0, 60), (48, 58), (100, 62), (100, 100), (0, 100)], .8), ([(24, 32), (74, 34), (74, 50), (50, 46), (24, 42)], .5)],
    ),
    "pack_noise_white": (
        [(ALL, .4)],
        [([(46, 24), (60, 24), (64, 72), (40, 72)], .7), (below(73), .9)],
        [([(0, 52), (22, 52), (26, 70), (0, 74)], .5), ([(76, 30), (100, 30), (100, 62), (78, 62)], .5)],
    ),
    "pack_noise_pink": (
        [], [(below(61), 1)],
        [([(0, 0), (100, 0), (86, 40), (60, 56), (30, 60), (24, 40), (0, 30)], .5)],
    ),
    "pack_noise_brown": (
        [(ALL, .4)],
        [([(38, 52), (60, 51), (70, 60), (100, 66), (100, 84), (60, 76), (28, 68), (12, 62)], 1)], [],
    ),
    "journey_dome": ([([(43, 15), (55, 15), (57, 43), (46, 43)], .8)], [], []),
    "journey_clearing": (
        [(ALL, .8)],
        [([(36, 48), (62, 48), (58, 51), (40, 51)], .9)],
        [([(0, 50), (100, 50), (100, 100), (0, 100)], .9), ([(68, 16), (100, 12), (100, 48), (72, 48)], .3), ([(0, 12), (20, 12), (30, 48), (0, 50)], .3)],
    ),
    "ritual_focus": (
        [([(0, 0), (76, 0), (76, 62), (38, 62), (38, 44), (22, 38), (10, 40), (0, 44)], 1), ([(82.5, 0), (100, 0), (100, 62), (82.5, 62)], 1)],
        [], [([(4, 40), (38, 40), (38, 58), (4, 58)], .3), ([(66, 0), (76, 0), (76, 14), (40, 12)], .4)],
    ),
}


def layer(size, shapes, soft):
    big = (size[0] * 2, size[1] * 2)
    image = Image.new("L", big, 0)
    draw = ImageDraw.Draw(image)
    for polygon, value in shapes:
        draw.polygon([(x / 100 * big[0], y / 100 * big[1]) for x, y in polygon], fill=round(value * 255))
    return image.resize(size, Image.LANCZOS).filter(ImageFilter.GaussianBlur(soft))


def build(name, spec, size):
    red, green, blue = spec
    # Glass and window frames want a crisper edge than fields and water.
    room = bool(red) and red[0][0] is not ALL
    return Image.merge("RGB", (layer(size, red, 1.0 if room else 5), layer(size, green, 4), layer(size, blue, 7)))


def register(files):
    """Lists the maps in the asset registry; a new or changed one is pending."""
    path = ROOT / "assets/registry/scene_maps.json"
    old = {row["file"]: row for row in json.loads(path.read_text(encoding="utf-8"))["assets"]} if path.exists() else {}
    source = "tools/art/scene_maps.py"
    digest = lambda file: hashlib.sha256((ROOT / file).read_bytes()).hexdigest()
    today = datetime.date.today().isoformat()
    rows = []
    for file in files:
        name = file.split("/")[-1][:-5]
        row = {
            "id": f"map.{name.replace('_', '-')}", "title": f"Movement map: {name.replace('_', ' ')}",
            "kind": "art", "category": "Living scenes", "subcategory": "Movement map (never shown)",
            "file": file, "originalFile": source, "originalSha256": digest(source), "sha256": digest(file),
            "sourceType": "Original data, areas marked by hand", "sourceUrl": None, "author": "Sonvella",
            "license": "LicenseRef-Sonvella-Original", "licenseEvidence": "docs/UX_REDESIGN.md",
            "commercialUse": "pending", "redistribution": "pending", "licenseReview": "pending",
            "attributionRequired": False, "attribution": None, "acquired": today, "verified": None,
            "modifications": ["Areas filled, softened and stored as lossless WebP."],
            "model": None, "version": None, "prompt": None, "seed": None, "qualityReview": "pending",
            "reviewer": "Owner review pending", "restrictions": [], "placeholder": False,
        }
        kept = old.get(file)
        if kept and kept["sha256"] == row["sha256"]:
            row = {**kept, "originalSha256": row["originalSha256"]}
        rows.append(row)
    path.write_text(json.dumps({"schemaVersion": 1, "assets": rows}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
    # The generated credits list every registered file, in order of id.
    credits = ROOT / "assets/registry/asset_credits.json"
    listed = {row["id"]: row for row in json.loads(credits.read_text(encoding="utf-8")) if not row["id"].startswith("map.")}
    keys = ("id", "title", "author", "license", "attribution", "sourceUrl")
    listed.update({row["id"]: {key: row[key] for key in keys} for row in rows})
    body = json.dumps([listed[key] for key in sorted(listed)], indent=2, ensure_ascii=False) + "\n"
    credits.write_text(body, encoding="utf-8", newline="\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--look", type=pathlib.Path)
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = [(n, s, (512, 288), ART / f"{n}.webp", n) for n, s in WIDE.items()]
    jobs += [(n, s, (320, 480), ART / f"tall/{n}.webp", f"tall_{n}") for n, s in TALL.items()]
    for name, spec, size, painting, out in jobs:
        assert painting.exists(), painting
        image = build(name, spec, size)
        image.save(OUT / f"{out}.webp", lossless=True, method=6)
        if args.look:
            args.look.mkdir(parents=True, exist_ok=True)
            base = Image.open(painting).convert("RGB").resize((size[0] * 2, size[1] * 2)).point(lambda v: min(255, int(v * 1.5)))
            ImageChops.screen(base, image.resize(base.size).point(lambda v: v // 2)).save(args.look / f"{out}.jpg")
    register([f"assets/art/maps/{job[4]}.webp" for job in jobs])
    print(f"{len(jobs)} maps, {sum(f.stat().st_size for f in OUT.glob('*.webp')) // 1024} KB")


if __name__ == "__main__":
    main()
