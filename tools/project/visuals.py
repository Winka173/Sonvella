"""Render brand marks and compressed key art, register all platform renditions."""
from pathlib import Path
import hashlib
import json
import math
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
DATE = "2026-11-26"
EVIDENCE = "content/provenance/visual-production.md"
HERO = "content/artwork_sources/rain_observatory.png"
PROMPT = "Use case: stylized-concept. Original landscape key art for Sonvella’s Rain Observatory immersive audio player. Wide cinematic 16:9 view from a rain-soaked hillside, a small century-old alpine astronomical observatory with a patinated copper dome and a honey-lit reading room slightly right of centre, wet stepping stones, tall nearly-black fir silhouettes, receding spruce ridges, long skeins of cool rain and evening mist, a small break of pale light in the storm beyond the dome. Rich painterly editorial landscape, carefully composed large shapes and finely observed details, muted midnight indigo, deep juniper, blue-grey and warm amber; tactile brush and soft film grain. Lower left stays naturally dark, subject recognizable in a centred mobile crop, no text, letters, logos, people, borders or graphic panels. Peaceful and sheltering."

def hash_file(path):
    with (ROOT / path).open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def mark(transparent=False):
    size = 1024
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0)) if transparent else Image.new("RGB", (size, size), "#15231f")
    pen = ImageDraw.Draw(image)
    sage, amber = "#d4e2c9", "#e3ac69"
    pen.arc((236, 340, 788, 874), 187, 353, fill=sage, width=25)
    wave = [(228,636),(332,636),(399,555),(473,666),(559,494),(628,599),(675,567),(721,636),(796,636)]
    pen.line(wave, fill=sage, width=24, joint="curve")
    for x,y in wave:
        pen.ellipse((x-11,y-11,x+11,y+11),fill=sage)
    pen.polygon([(570,220),(582,259),(620,271),(582,283),(570,322),(558,283),(520,271),(558,259)], fill=amber)
    return image

def entry(path, original, kind, title, modifications):
    return dict(id=("world.rain-observatory.art" if kind=="art" else "mark."+hashlib.sha256(path.encode()).hexdigest()[:12]),
        title=title, kind=kind, category="Visual Worlds" if kind=="art" else "Sonvella brand",
        subcategory="Alpine observatory" if kind=="art" else "Launcher and splash", file=path,
        originalFile=original, originalSha256=hash_file(original), sha256=hash_file(path), sourceType="AI-generated" if kind=="art" else "Original geometric artwork",
        sourceUrl="https://openai.com/policies/row-terms-of-use/" if kind=="art" else None,
        author="Sonvella / OpenAI image generation" if kind=="art" else "Sonvella",
        license="LicenseRef-OpenAI-Output" if kind=="art" else "LicenseRef-Sonvella-Original",
        licenseEvidence=EVIDENCE, commercialUse="pending", redistribution="pending", licenseReview="pending",
        attributionRequired=False, attribution=None, acquired=DATE, verified=None, modifications=modifications,
        model="OpenAI built-in image generation" if kind=="art" else None, version=None, prompt=PROMPT if kind=="art" else None,
        seed=None, qualityReview="pending", reviewer="Developer checked composition and crop; publisher review pending" if kind=="art" else "Pending brand review",
        restrictions=["Publisher review pending before commercial distribution."], placeholder=False)

def render():
    dst = ROOT/"assets/registry/art.json"
    cache = {x["file"]: x for x in json.loads(dst.read_text(encoding="utf-8"))["assets"]} if dst.exists() else {}
    def fresh(path, original):
        old = cache.get(path)
        return (old and (ROOT/path).is_file() and hash_file(original)==old["originalSha256"]
                and hash_file(path)==old["sha256"])
    hero_path = "assets/art/rain_observatory.webp"
    if not fresh(hero_path, HERO):
        with Image.open(ROOT/HERO) as im:
            im.convert("RGB").save(ROOT/hero_path, quality=88, method=6)
    entries = [entry(hero_path, HERO, "art", "Rain Observatory", ["Encoded original to WebP quality 88 without crop."])]
    source = "tools/project/visuals.py"
    art = mark()
    targets = {p.relative_to(ROOT).as_posix(): Image.open(p).width for pattern in (
        "web/icons/*.png","web/favicon.png","ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png",
        "android/app/src/main/res/mipmap-*/ic_launcher.png") for p in ROOT.glob(pattern)}
    targets["windows/runner/resources/app_icon.ico"] = 256
    foreground = "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png"
    targets[foreground] = 432
    for scale in range(1,4):
        suffix = "" if scale==1 else f"@{scale}x"
        targets[f"ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{suffix}.png"] = 112*scale
    for path, size in sorted(targets.items()):
        if not fresh(path, source):
            source_image = mark(transparent=True) if path == foreground else art
            thumb = source_image.resize((size,size), Image.Resampling.LANCZOS)
            if path.endswith(".ico"):
                thumb.save(ROOT/path, sizes=[(n,n) for n in (16,24,32,48,64,128,256)])
            else:
                thumb.save(ROOT/path)
        entries.append(entry(path,source,"icon","Observatory mark", [f"Rendered antialiased brand mark for {path}, {size} pixels."]))
    dst.parent.mkdir(parents=True,exist_ok=True)
    # Preserve reviewer decisions on identical artifacts.
    for i, current in enumerate(entries):
        if fresh(current["file"],current["originalFile"]) and current["sha256"] == cache[current["file"]]["sha256"]:
            entries[i] = cache[current["file"]]
    data=json.dumps({"schemaVersion":1,"assets":entries},ensure_ascii=False,indent=2)+"\n"
    if not dst.exists() or dst.read_text(encoding="utf-8") != data:
        dst.write_text(data,encoding="utf-8")
    print(f"{len(entries)} visual renditions registered")

if __name__ == "__main__":
    render()
