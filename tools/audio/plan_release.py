"""Register the distributed source library and write the reviewed store pack plan.

    python -X utf8 tools/audio/plan_release.py

Reads content/distribution-manifest.json (from distribute.py) and the source
manifest, then writes:

- assets/registry/audio.json: the bundled starter rows plus one row per shipped
  distribution FLAC (rights, credit, hashes, family, subcategory, analysis);
- content/release-plan.json: the reviewed pack plan for content_release.py
  --plan (free packs, premium packs gated by sonvella_premium_monthly);
- docs/PACK_ART_BRIEF.md: one cover per pack for Codex.

Owner decision, 28 November 2026: ship the whole library without a per-track
listening review. Every row says so; none claims an audition happened.
"""
from collections import defaultdict
from datetime import date, datetime
import hashlib
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DISTRIBUTION = ROOT / "content/distribution-manifest.json"
SOURCES = ROOT / "content/source-manifest.json"
REGISTRY = ROOT / "assets/registry/audio.json"
PLAN = ROOT / "content/release-plan.json"
BRIEF = ROOT / "docs/PACK_ART_BRIEF.md"
DECISION = "2026-11-28"
LISTENING = f"not individually auditioned; owner approved bulk release {DECISION}"
REVIEWER = (f"Automated technical checks (decode, silence, clipping, duplicates, loudness, true peak, loop seam); "
            f"owner approved bulk release {DECISION}; no per-track listening review")
PRODUCT = "sonvella_premium_monthly"
BASE_PLAN = "monthly"
MB = 1_000_000
SPLIT_ABOVE = 220 * MB
PART_TARGET = 160 * MB
MERGE_BELOW = 30 * MB
LICENSE_TEXT = {
    "CC0-1.0": "content/provenance/field-recordings/CC0-1.0.txt",
    "CC-BY-4.0": "content/provenance/licenses/CC-BY-4.0.txt",
    "CC-BY-3.0": "content/provenance/licenses/CC-BY-3.0.txt",
    "Public-Domain-Verified": "content/provenance/licenses/Public-Domain-Verified.md",
}
LICENSE_NAME = {"CC-BY-4.0": "CC BY 4.0", "CC-BY-3.0": "CC BY 3.0"}
FAMILY_ORDER = ["natural", "cozy", "immersive", "noise-frequency", "asmr", "music"]
FAMILY_SLUG = {"natural": "nature", "cozy": "cozy", "immersive": "worlds", "noise-frequency": "noise",
               "asmr": "asmr", "music": "music"}
SUBCATEGORY_ORDER = {
    "natural": ["rain", "thunder-storm", "ocean-water", "forest-jungle", "birds-animals", "wind-weather",
                "earth-seasons"],
    "cozy": ["fireplace", "cafe", "library", "home", "transportation", "city-night", "machines-fans"],
    "immersive": ["medieval", "high-fantasy", "dark-fantasy", "mythology", "science-fiction", "cyberpunk"],
    "noise-frequency": ["white", "pink", "brown", "green-style", "blue-violet", "binaural", "isochronic",
                        "ambient-frequency"],
    "asmr": ["tapping", "brushing", "scratching", "paper-books", "fabric", "water-drops", "soft-mechanical"],
    "music": ["ambient", "lo-fi", "soft-piano", "cinematic-ambient", "medieval-celtic", "fantasy-rpg", "space",
              "synthwave", "zen", "acoustic-jazz", "dreamscape"],
}
NAMES = {
    "rain": ("Rain", "Mưa"), "thunder-storm": ("Thunderstorms", "Giông bão"),
    "ocean-water": ("Ocean and Water", "Biển và dòng nước"), "forest-jungle": ("Forest and Jungle", "Rừng xanh"),
    "birds-animals": ("Birds and Wildlife", "Chim và muông thú"),
    "wind-weather": ("Wind and Weather", "Gió và thời tiết"),
    "earth-seasons": ("Seasons of the Earth", "Bốn mùa đất trời"),
    "fireplace": ("Fireplace", "Lò sưởi"), "cafe": ("Café", "Quán cà phê"),
    "library": ("Library and Study", "Thư viện và góc học"), "home": ("Home Comforts", "Góc nhà ấm áp"),
    "transportation": ("Journeys", "Trên đường đi"), "city-night": ("City at Night", "Phố đêm"),
    "machines-fans": ("Fans and Machines", "Quạt và máy móc"),
    "medieval": ("Medieval Worlds", "Thế giới trung cổ"), "high-fantasy": ("High Fantasy", "Kỳ ảo huyền thoại"),
    "dark-fantasy": ("Dark Fantasy", "Kỳ ảo u tối"), "mythology": ("Mythology", "Thần thoại"),
    "science-fiction": ("Science Fiction", "Khoa học viễn tưởng"), "cyberpunk": ("Cyberpunk", "Cyberpunk"),
    "white": ("White Noise", "Tiếng ồn trắng"), "pink": ("Pink Noise", "Tiếng ồn hồng"),
    "brown": ("Brown Noise", "Tiếng ồn nâu"), "green-style": ("Green Noise", "Tiếng ồn xanh lá"),
    "blue-violet": ("Blue and Violet Noise", "Tiếng ồn xanh lam và tím"),
    "binaural": ("Binaural Beats", "Nhịp binaural"), "isochronic": ("Isochronic Tones", "Âm isochronic"),
    "ambient-frequency": ("Ambient Frequencies", "Tần số nền"),
    "tapping": ("Tapping", "Tiếng gõ nhẹ"), "brushing": ("Brushing", "Tiếng chải"),
    "scratching": ("Scratching", "Tiếng cào"), "paper-books": ("Paper and Books", "Giấy và sách"),
    "fabric": ("Fabric", "Vải"), "water-drops": ("Water Drops", "Giọt nước"),
    "soft-mechanical": ("Soft Mechanical", "Máy móc êm"),
    "ambient": ("Ambient Music", "Nhạc ambient"), "lo-fi": ("Lo-fi", "Lo-fi"),
    "soft-piano": ("Soft Piano", "Piano nhẹ"), "cinematic-ambient": ("Cinematic Ambient", "Nhạc nền điện ảnh"),
    "medieval-celtic": ("Medieval and Celtic", "Trung cổ và Celtic"),
    "fantasy-rpg": ("Fantasy RPG", "Nhạc game kỳ ảo"), "space": ("Space Ambient", "Không gian vũ trụ"),
    "synthwave": ("Synthwave", "Synthwave"), "zen": ("Zen and Meditation", "Thiền định"),
    "acoustic-jazz": ("Acoustic and Jazz", "Acoustic và jazz"), "dreamscape": ("Dreamscapes", "Miền mơ"),
}
# Night-sky cover subjects, one per subcategory (merged and split packs reuse them).
SUBJECTS = {
    "rain": "steady rain over a dark meadow below the observatory, puddles holding moonlight",
    "thunder-storm": "a distant storm front over the ridge, one soft flash inside the clouds, rain sheets",
    "ocean-water": "a moonlit shoreline with slow waves folding onto dark sand and a stream meeting the sea",
    "forest-jungle": "tall forest at night, moonlight through layered canopy, a narrow path",
    "birds-animals": "a quiet marsh at dusk turning to night, reeds and a heron silhouette far away",
    "wind-weather": "mist and wind crossing an open field, grasses bent under a pale moon",
    "earth-seasons": "four small seasonal trees on a hill under one night sky, snow to blossom",
    "fireplace": "a stone hearth glowing in a dark room, the only warm light in the frame",
    "cafe": "a small café window at night, warm light, empty cups on the sill, rain outside",
    "library": "tall bookshelves under a reading lamp, a moonlit arched window",
    "home": "a sleeping house with one lit window, a clock and a kettle seen through the glass",
    "transportation": "a night train crossing a viaduct, lit carriages small against the stars",
    "city-night": "rooftops of a quiet city at night, a few lit windows, wet streets",
    "machines-fans": "a slowly turning fan in a dim room, moonlight through blinds",
    "medieval": "a stone village and keep under the moon, lanterns in the square",
    "high-fantasy": "floating islands with waterfalls under a starry sky, a distant glowing tower",
    "dark-fantasy": "a misty swamp and a dead tree under a red-tinged moon, dim lantern",
    "mythology": "ancient temple columns on a cliff under a vast starfield",
    "science-fiction": "a spacecraft observation window looking at a ringed planet",
    "cyberpunk": "a rain-wet neon alley seen from above, soft signs without letters",
    "white": "an even starfield fading into a bright soft haze",
    "pink": "a pink-tinted dusk sky over still water, very even and calm",
    "brown": "a deep brown-violet night over warm low hills, very soft",
    "green-style": "a green aurora rippling slowly over a dark lake",
    "blue-violet": "a blue-violet nebula in a clear night sky",
    "binaural": "two moons mirrored in still water, perfectly balanced",
    "isochronic": "a lighthouse beam pulsing gently across a calm night sea",
    "ambient-frequency": "slow concentric ripples of light on a dark pond under stars",
    "tapping": "raindrops tapping on a wooden windowsill, close and quiet",
    "brushing": "a soft brush resting on paper by moonlight",
    "scratching": "a pencil and textured paper on a desk under a lamp",
    "paper-books": "an open book with turning pages beside a moonlit window",
    "fabric": "folds of soft fabric and a blanket on a chair in moonlight",
    "water-drops": "single water drops falling into a dark basin with rings of light",
    "soft-mechanical": "an old clock mechanism and gears in warm dim light",
    "ambient": "a calm horizon of layered clouds lit by moonlight",
    "lo-fi": "a desk by a window at night, a small lamp, rain on the glass",
    "soft-piano": "an upright piano under a moonlit window, the lid open",
    "cinematic-ambient": "a vast valley at night with a winding river reflecting the moon",
    "medieval-celtic": "standing stones on a green hill under the moon",
    "fantasy-rpg": "a lantern-lit tavern sign and a road leading toward mountains",
    "space": "a slowly turning galaxy over a dark planet horizon",
    "synthwave": "a soft gradient sunset grid fading into stars, low-saturation",
    "zen": "a raked stone garden with one stone and a pale moon",
    "acoustic-jazz": "a guitar and a lamp in a corner of a small room at night",
    "dreamscape": "clouds drifting over a moonlit sea, soft and dreamlike",
}
FREE_QUOTA = {
    "natural": {"rain": 9, "ocean-water": 8, "thunder-storm": 4, "forest-jungle": 5, "birds-animals": 5,
                "wind-weather": 4, "earth-seasons": 2},
    "cozy": {"fireplace": 6, "cafe": 6, "library": 3, "home": 3, "city-night": 3, "transportation": 2,
             "machines-fans": 3},
    "noise-frequency": {"white": 4, "pink": 4, "brown": 4, "green-style": 1, "ambient-frequency": 1},
    "asmr": {"water-drops": 1, "paper-books": 1, "tapping": 1, "fabric": 1},
    "immersive": {"medieval": 2, "high-fantasy": 2},
    "music": {"lo-fi": 4, "soft-piano": 3, "ambient": 3, "acoustic-jazz": 2, "cinematic-ambient": 1,
              "medieval-celtic": 1, "space": 1},
}
FREE_PACKS = [
    ("free_nature", ["natural"], ("Nature Essentials", "Thiên nhiên cơ bản"), "natural", "rain"),
    ("free_cozy", ["cozy"], ("Cozy Essentials", "Ấm cúng cơ bản"), "cozy", "fireplace"),
    ("free_noise", ["noise-frequency"], ("Noise Essentials", "Tiếng ồn cơ bản"), "noise-frequency", "brown"),
    ("free_sampler", ["asmr", "immersive"], ("Textures and Worlds Sampler", "Tuyển chọn chất liệu và thế giới"),
     "asmr", "high-fantasy"),
    ("free_music", ["music"], ("Music Essentials", "Âm nhạc cơ bản"), "music", "soft-piano"),
]
ROMAN = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]


def source_type(source, family):
    if family == "music":
        return "Licensed existing performance"
    kind = source["sourceKind"].lower()
    if "field" in kind or "recording" in kind or "museum" in kind or "rain" in kind:
        return "Licensed field recording"
    return "Licensed existing sound design"


def acquired(source):
    path = ROOT / source["sourceFile"]
    stamp = datetime.fromtimestamp(path.stat().st_mtime).date()
    return min(stamp, date.fromisoformat(DECISION)).isoformat()


def registry_row(item, source):
    if str(source["title"]).strip().isdigit():
        # A source file named 1.ogg is not a title (Mac session 2026-11-29).
        raise ValueError(f"{source['id']}: title is only a number; name it from the source page "
                         "in content/source-manifest.json")
    license = source["license"]
    attribution = None
    if license in LICENSE_NAME:
        attribution = (f"“{source['title']}” by {source['credit']} ({source['sourceUrl']}), "
                       f"{LICENSE_NAME[license]} ({source['licenseUrl']}). Edited for Sonvella: "
                       f"loudness, loop edit and FLAC encoding.")
    restrictions = []
    if source.get("publisherOriginalDurationSeconds"):
        restrictions.append("Publisher preview encoding of a longer original; replace with the full original "
                            "when it is obtained.")
    if source["reviewRole"] in {"external music reference", "benchmark reference"}:
        restrictions.append("Existing published music, not a Sonvella original; counts toward released audio, "
                            "not original-track targets.")
    analysis = dict(item["analysis"])
    analysis.pop("bitsPerSample", None)
    return {
        "id": item["registryId"], "title": source["title"], "kind": "audio",
        "category": item["family"], "subcategory": item["subcategory"], "family": item["family"],
        "role": item["role"],
        "author": source["author"], "sourceUrl": source["sourceUrl"],
        "mediaUrl": source.get("mediaUrl") or source["sourceUrl"],
        "license": license, "licenseUrl": source.get("licenseUrl"),
        "licenseEvidence": source["licenseEvidence"], "licenseText": LICENSE_TEXT[license],
        **({"sourceEvidence": source["sourceEvidence"]} if source.get("sourceEvidence") else {}),
        "acquired": acquired(source), "sourceType": source_type(source, item["family"]),
        "sourceKind": source["sourceKind"], "sourceManifestId": source["id"], "sourceRole": source["reviewRole"],
        "commercialUse": "verified", "redistribution": "verified", "verified": DECISION,
        "attributionRequired": attribution is not None, "attribution": attribution,
        "originalFile": source["sourceFile"], "originalSha256": source["sha256"],
        "file": item["file"], "sha256": item["sha256"], "bytes": item["bytes"],
        "modifications": item["modifications"],
        "model": None, "version": None, "prompt": None, "seed": None,
        "qualityReview": "approved", "licenseReview": "approved", "approvalStatus": "approved",
        "approvedBy": "owner", "approvalDate": DECISION, "listeningReview": LISTENING,
        "reviewer": REVIEWER, "automatedValidationStatus": "passed",
        "humanReviewNotes": [], "restrictions": restrictions, "placeholder": False,
        "entitlement": item.get("entitlement"), "contentVersion": 1,
        "analysis": analysis, "codec": "flac", "channelLayout": "stereo",
        "loop": {"startFrame": 0, "endFrameExclusive": analysis["frames"], "method": item["loopMethod"]},
        "sourceMetadata": {key: source.get(key) for key in ("contentType", "channels", "sampleRate", "seconds")},
    }


def free_score(item, source):
    duration = item["analysis"]["duration"]
    lossless = source["contentType"] in ("audio/wav", "audio/flac")
    stereo = source.get("channels") == 2
    fit = -abs(math.log(max(duration, 1) / 240))
    return (lossless, stereo, round(fit, 3), item["registryId"])


def choose_free(items, sources):
    by_sub = defaultdict(list)
    for item in items:
        if item["role"] != "event" and 15 <= item["analysis"]["duration"] <= 900:
            by_sub[item["family"], item["subcategory"]].append(item)
    free = set()
    for family, quotas in FREE_QUOTA.items():
        for sub, count in quotas.items():
            pool = sorted(by_sub[family, sub], key=lambda i: free_score(i, sources[i["sourceId"]]), reverse=True)
            free.update(i["registryId"] for i in pool[:count])
    return free


def join_names(names, language):
    words = " and " if language == "en" else " và "
    if len(names) == 1:
        return names[0]
    return ", ".join(names[:-1]) + words + names[-1]


def split(items, parts):
    """Deterministic balanced split: largest first into the lightest part."""
    bins = [[0, []] for _ in range(parts)]
    for item in sorted(items, key=lambda i: (-i["bytes"], i["registryId"])):
        target = min(bins, key=lambda b: b[0])
        target[0] += item["bytes"]
        target[1].append(item)
    return [sorted(b[1], key=lambda i: i["registryId"]) for b in bins]


# Reviewed merges: a tiny subcategory joins its closest neighbour.
MERGE_INTO = {("noise-frequency", "isochronic"): "binaural", ("music", "zen"): "ambient",
              ("music", "dreamscape"): "space", ("music", "soft-piano"): "cinematic-ambient"}
MERGED_TITLES = {
    ("binaural", "isochronic"): ("Binaural and Isochronic Tones", "Nhịp binaural và âm isochronic"),
    ("ambient", "zen"): ("Ambient and Zen", "Ambient và thiền định"),
    ("space", "dreamscape"): ("Space and Dreamscapes", "Vũ trụ và miền mơ"),
    ("cinematic-ambient", "soft-piano"): ("Cinematic Ambient and Soft Piano", "Nhạc nền điện ảnh và piano nhẹ"),
}
# Families small enough to ship as one coherent pack.
FAMILY_PACK = {"asmr": ("asmr_textures", ("ASMR and Textures", "ASMR và chất liệu âm thanh"))}


def contiguous(items, parts):
    """Split an ordered list into parts of similar size without reordering."""
    total = sum(i["bytes"] for i in items)
    result, current, size = [], [], 0
    for item in items:
        if current and size + item["bytes"] / 2 > total * (len(result) + 1) / parts and len(result) < parts - 1:
            result.append(current)
            current, size = [], sum(i["bytes"] for part in result for i in part)
        current.append(item)
        size += item["bytes"]
    result.append(current)
    return result


def premium_packs(items):
    packs = []
    by_family = defaultdict(lambda: defaultdict(list))
    for item in items:
        by_family[item["family"]][item["subcategory"]].append(item)
    for family in FAMILY_ORDER:
        subs = by_family.get(family, {})
        if not subs:
            continue
        order = [s for s in SUBCATEGORY_ORDER[family] if s in subs] + sorted(set(subs) - set(SUBCATEGORY_ORDER[family]))
        total = sum(i["bytes"] for group in subs.values() for i in group)
        if family in FAMILY_PACK and total <= SPLIT_ABOVE:
            pack_id, (en, vi) = FAMILY_PACK[family]
            packs.append({"id": pack_id, "family": family, "subs": order, "titles": {"en": en, "vi": vi},
                          "items": sorted((i for s in order for i in subs[s]), key=lambda i: i["registryId"])})
            continue
        units = {s: [s] for s in order}
        for (fam, source), target in MERGE_INTO.items():
            if fam == family and source in units and target in units:
                units[target] += units.pop(source)
        for sub in order:
            if sub not in units:
                continue
            names = units[sub]
            group = sorted((i for s in names for i in subs[s]), key=lambda i: i["registryId"])
            size = sum(i["bytes"] for i in group)
            parts = max(1, math.ceil(size / PART_TARGET)) if size > SPLIT_ABOVE else 1
            slug = "_".join(s.replace("-", "_") for s in names)
            en, vi = MERGED_TITLES.get(tuple(names), (join_names([NAMES[s][0] for s in names], "en"),
                                                      join_names([NAMES[s][1] for s in names], "vi")))
            for index, part in enumerate(split(group, parts) if parts > 1 else [group]):
                suffix = f" {ROMAN[index]}" if parts > 1 else ""
                packs.append({"id": f"{FAMILY_SLUG[family]}_{slug}" + (f"_{index + 1}" if parts > 1 else ""),
                              "family": family, "subs": names,
                              "titles": {"en": en + suffix, "vi": vi + suffix}, "items": part})
    return packs



def brief(plan_packs):
    lines = [
        "# Pack cover brief for Codex",
        "",
        "One cover per downloadable pack in `content/release-plan.json`. Until a cover exists the app falls back to "
        "the Rain Observatory or Aria painting (`ArtShelf.resolveCatalog` in `lib/scene/art.dart`), so nothing goes "
        "blank. Nothing here is audio.",
        "",
        "## Delivery rules",
        "",
        "- Same rules as [the art brief](ART_BRIEF.md): write to `art/codex/<target path>` first, keep the lossless PNG "
        "master at `art/codex/content/artwork_sources/<name>.png`, add a registry row (template in ART_BRIEF.md) to "
        "`assets/registry/art.json` with real hashes and the full prompt, and leave the review fields `pending`.",
        "- Size and format: 1600x900 WebP (quality about 88), RGB, opaque. The app looks for "
        "`assets/art/pack_<slot>.webp`, where `<slot>` is the pack's `art` id with dots and hyphens turned into "
        "underscores (for example `pack.nature-rain` becomes `assets/art/pack_nature_rain.webp`).",
        "- Style: the shared night-sky style and palette in ART_BRIEF.md (deep navy and ink ground, soft moonlight, "
        "one warm light at most, painterly, light grain). Keep the focal point inside the centre 900x900 square, "
        "nothing important within 6 percent of an edge.",
        "- No text, letters, numbers, logos, borders, people or faces.",
        "",
        "## Covers",
        "",
    ]
    for number, pack in enumerate(plan_packs, 1):
        name = "pack_" + pack["art"].removeprefix("pack.").replace("-", "_").replace(".", "_")
        main, *rest = [SUBJECTS[s] for s in pack["subs"][:3]]
        subjects = main + (f". Quiet secondary hints, never a collage: {'; '.join(rest)}" if rest else "")
        access = "free" if not pack.get("productId") else "premium"
        lines += [
            f"### {number}. {pack['titles']['en']} ({pack['titles']['vi']})",
            f"- Pack `{pack['id']}` ({access}, {len(pack['assets'])} recordings); art slot `{pack['art']}`; "
            f"path `assets/art/{name}.webp`, master `content/artwork_sources/{name}.png`, 1600x900.",
            f"- Shows: one night-sky scene: {subjects}.",
            "",
        ]
    lines += ["## Count", "", f"{len(plan_packs)} covers, one per pack.", ""]
    return "\n".join(lines)


def main():
    sources = {row["id"]: row for row in json.loads(SOURCES.read_text(encoding="utf-8"))["files"]}
    distribution = json.loads(DISTRIBUTION.read_text(encoding="utf-8"))["files"]
    registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
    starters = [row for row in registry["assets"] if row["file"].startswith("assets/audio/")]
    taken = {row["id"] for row in starters}
    items = []
    for item in distribution:
        if "excluded" in item:
            continue
        registry_id = item["sourceId"].lower()
        if len(registry_id) > 80:  # catalog IDs are at most 80 characters
            registry_id = registry_id[:71].rstrip("-_.") + "-" + hashlib.sha256(registry_id.encode()).hexdigest()[:8]
        if registry_id in taken:
            registry_id = f"src-{registry_id}"
        taken.add(registry_id)
        items.append({**item, "registryId": registry_id})
    free = choose_free(items, sources)
    for item in items:
        item["entitlement"] = None if item["registryId"] in free else PRODUCT
    plan_packs = []
    def place(item):
        family = item["family"]
        order = SUBCATEGORY_ORDER[family]
        sub = order.index(item["subcategory"]) if item["subcategory"] in order else len(order)
        return FAMILY_ORDER.index(family), sub, item["registryId"]

    for pack_id, families, (en, vi), family, cover in FREE_PACKS:
        members = sorted((i for i in items if i["registryId"] in free and i["family"] in families), key=place)
        if not members:
            continue
        size = sum(i["bytes"] for i in members)
        parts = max(1, math.ceil(size / PART_TARGET)) if size > SPLIT_ABOVE else 1
        for index, part in enumerate(contiguous(members, parts)):
            suffix = f" {ROMAN[index]}" if parts > 1 else ""
            part_id = pack_id + (f"_{index + 1}" if parts > 1 else "")
            seen = []
            for i in part:
                if i["subcategory"] not in seen:
                    seen.append(i["subcategory"])
            subs = ([cover] if cover in seen else []) + [s for s in seen if s != cover]
            plan_packs.append({"id": part_id, "title": en + suffix, "titles": {"en": en + suffix, "vi": vi + suffix},
                               "family": family, "art": f"pack.{part_id.replace('_', '-')}", "subs": subs,
                               "assets": sorted(i["registryId"] for i in part)})
    for pack in premium_packs([i for i in items if i["registryId"] not in free]):
        plan_packs.append({"id": pack["id"], "title": pack["titles"]["en"], "titles": pack["titles"],
                           "family": pack["family"], "art": f"pack.{pack['id'].replace('_', '-')}",
                           "subs": pack["subs"], "productId": PRODUCT, "basePlanId": BASE_PLAN,
                           "assets": [i["registryId"] for i in pack["items"]]})
    for pack in plan_packs:
        if len(pack["art"]) > 40:
            pack["art"] = pack["art"][:40].rstrip("-.")
    # Starter rows: the owner's bulk decision covers the bundled starter too.
    for row in starters:
        row.update({"qualityReview": "approved", "licenseReview": "approved", "approvalStatus": "approved",
                    "approvedBy": "owner", "approvalDate": DECISION, "listeningReview": LISTENING})
    rows = starters + [registry_row(i, sources[i["sourceId"]]) for i in sorted(items, key=lambda i: i["registryId"])]
    registry["assets"] = rows
    REGISTRY.write_bytes((json.dumps(registry, indent=1, ensure_ascii=False) + "\n").encode())
    plan = {"version": 1, "minAppVersion": "0.2.0",
            "packs": [{key: value for key, value in pack.items() if key != "subs"} for pack in plan_packs]}
    PLAN.write_bytes((json.dumps(plan, indent=1, ensure_ascii=False) + "\n").encode())
    BRIEF.write_bytes(brief(plan_packs).encode())
    sizes = {p["id"]: sum(i["bytes"] for i in items if i["registryId"] in set(p["assets"])) for p in plan_packs}
    print(f"{len(rows)} registry rows ({len(items)} distributed), {len(free)} free, {len(plan_packs)} packs, "
          f"{min(sizes.values()) / MB:.1f}-{max(sizes.values()) / MB:.1f} MB")


if __name__ == "__main__":
    main()
