"""Build and validate the Sonvella artwork review package with Pillow 10+."""

from argparse import ArgumentParser
from dataclasses import dataclass
from hashlib import sha256
from io import BytesIO
import json
from math import hypot
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageOps


ROOT = Path(__file__).resolve().parent
SOURCES = "content/artwork_sources"
ANDROID = "android/app/src/main/res"
IOS = "ios/Runner/Assets.xcassets"
MACOS = "macos/Runner/Assets.xcassets/AppIcon.appiconset"
INK = "#07080E"
RESAMPLE = Image.Resampling.LANCZOS
ACQUIRED = "2026-11-28"
ICO_SIZES = (16, 24, 32, 48, 64, 128, 256)
DENSITIES = ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi")
RAW_NAMES = {
    "rain_observatory": "exec-15b196af-454d-4f59-86fd-b5a2f6ccc8ac.png",
    "aria_studio": "exec-89028a1a-a72a-4cc9-8683-9d49631f7eae.png",
    "icon_mark": "exec-e6a3d2bf-b4e8-4346-bdcb-bf3c7969690b.png",
    "icon_master": "exec-062f0f02-6165-48a9-8a8e-ec355596fd47.png",
    "play_feature": "exec-bf2058a9-01fa-4b8e-a41f-309e20c40a41.png",
    "cover_world": "exec-08658195-44f0-4ad4-94ae-ce01923ee44d.png"
}
PROMPTS = {
    "rain_observatory": "Paint original artwork for an immersive audio studio. Quiet night over a sheltered place, large simple shapes, hand-painted gouache and soft oil-grain texture, soft moonlight, long cool skeins of rain, very light film grain, quiet and undramatic. Palette only and painterly interpolations: ink #07080E, navy #10121A #1C1F2B #2E3242, moonlight #F4EFE6 #BEBACB #A09CB0, mist and rain #9CC4EA #B9D8CB #A6D8C0, amber #F2D3A0 #F0C78E. A single warm light source is the only warmth in narrative paintings. No text, numbers, lettering, signatures, logos, branding, borders, graphic panels, people, stock-photo realism or existing artwork. Full-bleed unless transparent is specified. Paint at highest available native resolution.\nCreate a landscape painting composed for a 16:9 canvas. In a little alpine observatory a patinated dark copper dome crowns a slate-roofed reading room. A single honey-lit reading-room window is centered about 63% from the left and 57% down; position dome and room as a compact unit. Find a small pale break of moonlight behind the dome without a bright circular moon. Clearly render rain dripping from the projecting tiled roof gutter, a wet terrace, stepping stones on a rain-wet hillside, and near-black firs. A calm open field and mist-softened receding spruce ridges at left must read independently as a scene; the lower left remains naturally very dark. Rain falling before a cluster of spruce and terrace detail reads independently at right. Keep key elements at least 6% inside the image edges. Balance these three square viewing regions with the hut as the focal point at center-right. Long diagonal rain threads and broad unhurried brushwork.",
    "aria_studio": "Paint original artwork for an immersive audio studio. Quiet night over a sheltered place, large simple shapes, hand-painted gouache and soft oil-grain texture, soft moonlight, long cool skeins of rain, very light film grain, quiet and undramatic. Palette only and painterly interpolations: ink #07080E, navy #10121A #1C1F2B #2E3242, moonlight #F4EFE6 #BEBACB #A09CB0, mist and rain #9CC4EA #B9D8CB #A6D8C0, amber #F2D3A0 #F0C78E. A single warm light source is the only warmth in narrative paintings. No text, numbers, lettering, signatures, logos, branding, borders, graphic panels, people, stock-photo realism or existing artwork. Full-bleed unless transparent is specified. Paint at highest available native resolution.\nCreate a wide 16:9 landscape painting of an intimate music studio late at night for a solo piano Aria. Frame an elegant grand piano with a half-open lid at center-right, with its readable piano shape and a single amber lamp centered around x=65%, y=57%. A single tall window behind the piano shows silver-blue rain and dim moonlight. Broad ink shadows and empty uncluttered studio volume occupy the left. Make the piano and lamp recognizable when framed in a right-biased square or circular crop. Restrained soft moonlight, tactile brush, low contrast overall. No sheet music or writing. Show the piano clearly as a grand piano.",
    "launch_mark": "Create an original square 1024x1024 or larger raster illustration with a genuinely transparent alpha background. Draw only a compact pictogram of three simple parts for an atmospheric night-sky audio studio: a broad pale-moonlight observatory dome arc like a half circle with open base, one mint-blue ridge-shaped audio pulse crossing the base, and a single small copper four-point star fully inside the upper center-right of the dome. Visible contours should be clean, generously weighted (roughly 38 to 50 pixels solid at a 1024 canvas), use rounded ends, and must be recognizable at 16 px. The ridge and dome meet at both sides, creating one connected silhouette plus the little nested star. Subtle tactile paint only within shapes, moonlight #F4EFE6, mint #B9D8CB, copper-amber #F0C78E. No visual elements beyond these three, no exterior glow or shadow, no extra stars, no outline circle, no canvas color, no backdrop, no checkerboard rendered into the image, no letters, text, brand, logo, watermark, people or numbers. Center this wide half-dome composition horizontally and vertically with generous clear air around it. High-resolution single-color-ready icon source on real alpha.",
    "icon_master": "Create a perfectly square high-resolution seamless painted ground plate for an opaque night-sky app icon master. This image provides the ground and halo; a separate transparent generated dome and ridge pictogram will be composited in the exact center on top. Paint the entire canvas nearly black ink #07080E with a very faint deep navy gradient from #10121A to #1C1F2B and a soft restrained diffused moonlight halo at the geometric center. Keep the halo broad, atmospheric, low contrast with naturally feathered edges. It should read as quiet deep navy at the center; exact flat-looking #07080E at the four edges and all corners. Fine painterly grain strictly limited to the glow. Full-bleed opaque square. No discrete moon, stars, symbols, shape edges, light beams, objects, words, borders, logos, people, lettering, or watermark. Do not render a pictogram in this plate.",
    "play_feature": "Paint original artwork for an immersive audio studio. Quiet night over a sheltered place, large simple shapes, hand-painted gouache and soft oil-grain texture, soft moonlight, long cool skeins of rain, very light film grain, quiet and undramatic. Palette only and painterly interpolations: ink #07080E, navy #10121A #1C1F2B #2E3242, moonlight #F4EFE6 #BEBACB #A09CB0, mist and rain #9CC4EA #B9D8CB #A6D8C0, amber #F2D3A0 #F0C78E. A single warm light source is the only warmth in narrative paintings. No text, numbers, lettering, signatures, logos, branding, borders, graphic panels, people, stock-photo realism or existing artwork. Full-bleed unless transparent is specified. Paint at highest available native resolution.\nPaint an ultra-wide 2.048:1 store feature graphic composed for 1024x500. Center a single readable moon disc at x=25%, y=50%, diameter about 62% of image height. Its texture looks hand-painted, with pale gray-blue reflected moonlight and a deep navy lower rim. Just to the right and slightly below the disc, suggest an alpine observatory with a dark patinated dome and a single tiny softly amber reading-room window across broad brushed silhouettes. Observatory scene, dark fir ridges, and rain dissolve gradually into almost empty deep night sky toward the right. Large soft shapes throughout the middle 70% of the frame and very little fine detail, especially dead center; keep the moon and scene legible despite the center overlay. No panels or hard framing.",
    "cover_world": "Paint original artwork for an immersive audio studio. Quiet night over a sheltered place, large simple shapes, hand-painted gouache and soft oil-grain texture, soft moonlight, long cool skeins of rain, very light film grain, quiet and undramatic. Palette only and painterly interpolations: ink #07080E, navy #10121A #1C1F2B #2E3242, moonlight #F4EFE6 #BEBACB #A09CB0, mist and rain #9CC4EA #B9D8CB #A6D8C0, amber #F2D3A0 #F0C78E. A single warm light source is the only warmth in narrative paintings. No text, numbers, lettering, signatures, logos, branding, borders, graphic panels, people, stock-photo realism or existing artwork. Full-bleed unless transparent is specified. Paint at highest available native resolution.\nCompose a square 1:1 lock-screen painting at full quality. Recompose the alpine Rain Observatory from a closer viewpoint in the middle of the square: an immediately readable patinated copper dome and terraced slate-roofed reading room sheltering one honey-lit window precisely at the square center x=50%, y=50%. Include a wet terrace, a simple tiled roof edge, misty spruce ridges and near-black firs, steady cool rain, a small pale patch of sky. Use stepping stones in the dark foreground to lead attention to the centered window. Place all indispensable parts inside the central 80%, with dark edge shapes suitable for rounded corners. Uncluttered composition, large quiet forms, especially suitable to small cover thumbnails."
}

COVER_REFINEMENT_PROMPT = "Paint original artwork for an immersive audio studio. Quiet night over a sheltered place, large simple shapes, hand-painted gouache and soft oil-grain texture, soft moonlight, long cool skeins of rain, very light film grain, quiet and undramatic. Palette only and painterly interpolations: ink #07080E, navy #10121A #1C1F2B #2E3242, moonlight #F4EFE6 #BEBACB #A09CB0, mist and rain #9CC4EA #B9D8CB #A6D8C0, amber #F2D3A0 #F0C78E. A single warm light source is the only warmth in narrative paintings. No text, numbers, lettering, signatures, logos, branding, borders, graphic panels, people, stock-photo realism or existing artwork. Full-bleed unless transparent is specified. Paint at highest available native resolution.\nCompose a square 1:1 lock-screen painting at full quality. Recompose the alpine Rain Observatory from a closer viewpoint in the middle of the square: an immediately readable patinated copper dome and terraced slate-roofed reading room sheltering one honey-lit window precisely at the square center x=50%, y=50%. Include a wet terrace, a simple tiled roof edge, misty spruce ridges and near-black firs, steady cool rain, a small pale patch of sky. Use stepping stones in the dark foreground to lead attention to the centered window. Place all indispensable parts inside the central 80%, with dark edge shapes suitable for rounded corners. Uncluttered composition, large quiet forms, especially suitable to small cover thumbnails.\nImage 1 is the visual reference for the same original scene and painted night palette. Recompose with a slightly wider viewpoint and a little more breathing room, keeping the sense of intimacy. The highest tip of the copper dome must start below the 15% line, and the complete roof and reading-room window should fit within the middle 80% of both axes. Put the geometric center of the amber glazing (the full group of window panes, not a reflection) at exactly x=50%, y=50%. Put the window visibly higher on the canvas than in the reference. Keep enough dark sky above the entire unbroken dome and enough dark foreground beneath the wet steps. The warm reading room is the sole point of warmth. Cool moonlit mist in the background may suggest a small opening in the clouds without a separate bright moon. Return a single full-bleed square painting."

SCENE_STYLE = "Paint one original high-quality full-bleed landscape, 16:9 wide (ideally 2048×1152 or larger), an opaque environmental painting for Sonvella's scene collection. Reference image 1 is the established Rain Observatory, model for its actual copper dome, slate tiles, stone walls, wet terrace, spruce ridges, muted midnight navy and honey window. Reference image 2 is Aria Studio, model for warm quiet interiors and the same tactile medium. Use both only as family reference and paint the new viewpoint requested here. Match their softly textured gouache/oil brushwork with broad value masses, atmospheric perspective, very light grain, and carefully placed highlights. Deep ink #07080E and navy #10121A #1C1F2B #2E3242, subdued moonlight #F4EFE6 #BEBACB #A09CB0, blue rain #9CC4EA and desaturated mint #B9D8CB #A6D8C0. A single honey/amber source #F2D3A0 #F0C78E where called for. Calm and intimate, legible in a cropped circular thumbnail. The composition is viewed through a central moon disc at x 50%, y 53%, whose radius is 38% of image height. Place the primary focal point and the detail named below near x 50%, y 51% and comfortably within the inner 28% of image height as a radius around that center. Keep important features at least 6% from any edge and paint quiet continuation beyond the disc to allow slow visual drift. Subtle rain only where specified; a live rain layer is added during playback. No text, letters, numerals, logos, brands, people, signatures, watermark, framing, panel, graphic overlays or stock-photo rendering. Give one scene only."
SCENE_PROMPTS = {
    "rain_outdoor": "Outdoor rain, a wide view from the open hillside below the observatory. A rain-dark meadow with a few slanted cool skeins, wet stepping stones leading upward, and shallow puddles gently catching moonlight. In the middle distance a small, clear copper dome sits on the ridge, with its one honey-lit reading-room window just above the center. Set the hillside and wet ground across the frame, not a close architectural portrait.",
    "rain_terrace": "Concrete terrace in a warm summer shower, a viewpoint facing across the observatory terrace toward its low stone parapet and two empty planters. A wedge of honey light from the reading-room window falls onto wet concrete in the exact middle of the composition and is the main focal feature. Suggest very fine splashes and wet, lightly pooling concrete. Give the slab space and a sense of close shelter, with slate-blue spruce beyond the parapet.",
    "rain_window": "Windowpane from inside the dark reading room. A tall pane fills much of the scene. Paint a few clearly readable, slender falling drop trails and scattered smaller beads on the center of that pane. A soft pale break of moonlight through the unfocused spruce ridges behind brings the drops into relief. A plain wooden sill along the bottom and dim ink-blue jambs at each side. Spare and quiet, primarily cool colors, a close painterly study of one pane.",
    "rain_roof": "Sheltered interior of the attic under the observatory's tiled roof. Dark sloping timber rafters frame a single compact skylight in the center. Its glass has a few barely visible rain streaks, with cool blue night showing through. A small low amber lamp rests on a beam nearby and gently lights aged wood, without competing with the skylight. An intimate upward view in deep shadows.",
    "rain_gutter": "Close-up along the rounded patinated copper gutter on the observatory roof. The gutter's lip runs diagonally but mostly across the upper middle of the canvas, with an obvious cool drop gathering on it at the focal center and another falling, plus a few luminous little splashes landing in the channel. Intimate painterly macro distance so the blue-green verdigris and wet metal read clearly. The distant window contributes one tiny, soft honey blur well behind the focused lip. The roof and background recede into painterly ink.",
    "rain_roof_gutter": "An exterior view from terrace height, close enough to look squarely across the slate-tiled roof edge of the observatory's reading room. The eave runs just above the image center. A delicate continuous sheen of rainwater sheets off several tiles into the patinated copper gutter, clearly leading to a dark downpipe. A warm honey window sits below the eave near the center of the composition. Compose as a wider architectural view than the separate macro gutter picture, with roof and wall both clearly visible.",
    "wind_field": "A low viewpoint across the open field below the observatory ridge in field wind, with NO rain. Long wet meadow grass bends together in one direction across the scene. Subtle horizontal low banks of mist drift across the middle, with receding spruce ridges and a pale moonlit cloud break. Keep the central area focused on the wind-bent grass and mist. If the observatory is visible, a little unlit silhouette toward the left third. A subdued, soft cool palette.",
    "ritual_focus": "A calm reading-room desk at night, viewed at seated height. Center a single shaded amber desk lamp and the open blank notebook it illuminates, with a simple cup and a closed wooden pencil box nearby. Absolutely blank pages with no text or markings. Behind, the soft cool rainy reading-room window continues into shadows. Orderly and quiet, with the desk's softly brushed timber leading gently into the centered warm focal area.",
    "ritual_breathe": "Inside the observatory dome, looking upward at its curved, dark, patinated copper wall. Center the open observing slit, showing a calm patch of clear deep blue sky with a few tiny stars. One thin band of pale moonlight grazes the curve of the structure. A small unmistakable telescope silhouette sits slightly below and to one side of the clear opening, with ample visual breathing room. Still, spacious and cool. No amber lamp here.",
    "ritual_journey": "A stone path winds up the wet hillside to the observatory at late nightfall. Place the shelter at the top of the rising path, with the honey-lit window centered in the image. Make the gentle S-curve of the stones lead invitingly from the lower middle up to the little tile-roofed room and dark patinated dome. Low mist remains in the hollows, with sparse brush and distant dark spruce. A clear, inviting path across hill terrain.",
    "journey_approach": "The final stepping stones just before the observatory entrance, with the door much closer than in the sweeping hillside scene. Wet slabs lead from the lower middle directly to a plain timber door in a rough stone wall. The small inset honey-glowing window in the door is dead center. The lower curve of the dark patinated dome rises above the doorway and away out of frame. A few understated cool rain skeins and slick stone edges show arrival during steady night rain.",
    "journey_dome": "Piano under the same observatory dome. Center a grand piano with its lid half open and one soft shaded amber lamp together beneath the broad dark patinated copper ceiling. Use the Aria reference for the instrument design and warm lacquer highlights. The closed glazed observing slit high above is visibly wet with cool rain, and ribs curve out to the sides. The small, round room feels warm and sheltered with the piano and lamp making one central readable silhouette.",
    "journey_clearing": "The rain is thinning as clouds part above the spruce ridge. Put a small, painterly moon within a pale opening near the center, above a low band of subtly luminous mist slipping over the wet field. A few grass tips shine in the clearing. The copper observatory is behind us at the left third, a small subdued silhouette. Make the cool open sky and fresh silver-blue light different from the earlier rain scenes and the wind study. Extremely subtle rain remnants only.",
}
SCENE_REFINEMENTS = {
    "rain_terrace": "Make a targeted edit to this existing original 16:9 painted terrace scene, reference image 1. Keep its night landscape, stone construction, single warm window at right, palette, paint texture, camera and framing. Completely remove all stems, leaves, blooms, soil and vines from both terrace planters. Keep both pots as weathered empty vessels and show their visible open dark mouths and cool wet rims. Keep the reflective concrete terrace and soft splashes; lift the upper tip of its broad wedge of honey light slightly toward the picture's horizontal and vertical center, still following the slab perspective. Let the same window be the only source of warm color. Soften the bright moon into a cooler, lower-contrast cloud break, and leave the blue forest in place. Output one high-resolution full-bleed 16:9 original painting, opaque. No text, lettering, numbers, logos, people, borders, or watermark.",
    "wind_field": "Make a precise edit to this original 16:9 landscape, reference image 1. Preserve the painted wind-bent grass, the strong sideways sweep of the low mist, cool navy and subdued mint palette, hushed spruce ridges, and the very small unlit observatory on the left. Replace the conspicuous round moon and bright ring high in the clouds with a dim, pale, elongated gap between cloud banks, suggesting indistinct cool moonlight coming through from behind. There is no visible lunar disk, warm lighting, rain, or droplets in the air. Keep the central viewer attention on the broad sweep of wind through the grass and mist. Match the original restrained painterly gouache/oil texture and composition. Full-bleed high-resolution 16:9 painting, opaque, no text, numbers, logos, people, borders, or watermark.",
}
PROMPTS["icon_mark"] = PROMPTS["launch_mark"]
PROMPTS["launch_mark"] = "Edit the supplied existing launch artwork for Sonvella. Reference image 1 is the exact existing original painting: preserve the silhouette, proportions, relative alignment, paint texture, pale #F4EFE6 observatory dome arc, #B9D8CB mint audio ridge and its one small #F0C78E four-point copper star. Repaint the rectangular cut-off glow as a much more restrained locally diffused colored bloom. Keep the arc, ridge and star crisp and the bloom smoothly decaying outward on all sides, including beyond the top of the dome and underneath the ridge. The only artwork is the same dome, ridge, and star. Square 1536×1536 or higher native resolution, with the crisp mark centered optically and spanning about 60–64% of the canvas width so that the glow becomes exactly fully transparent at least 12% inside each edge. Return a real RGBA transparent background; the outer margins, corners and unused space in the dome interior are truly transparent. No drawn checkerboard, black fill, tinted rectangle, flat backing, straight edge on any glow, hard falloff, extra symbols, lettering, logo, brand, numbers, watermark or people."


MASTER_TITLES = {
    "rain_observatory": "Rain Observatory",
    "aria_studio": "Goldberg Variations · Aria",
    "launch_mark": "Observatory launch mark",
    "icon_mark": "Observatory mark source for the existing icons",
    "icon_ground": "Observatory icon ground and halo",
    "icon_master": "Observatory icon master",
    "play_feature": "Google Play feature painting",
    "cover_world": "Rain Observatory lock-screen painting",
}
MASTER_SPECS = {
    "rain_observatory": ((1672, 941), "RGB"),
    "aria_studio": ((1672, 941), "RGB"),
    "launch_mark": ((1640, 1640), "RGBA"),
    "icon_mark": ((1536, 1536), "RGBA"),
    "icon_ground": ((1254, 1254), "RGB"),
    "icon_master": ((1024, 1024), "RGB"),
    "play_feature": ((1794, 876), "RGB"),
    "cover_world": ((1254, 1254), "RGB"),
}


@dataclass(frozen=True)
class Entry:
    file: str
    master: str
    title: str
    size: tuple[int, int]
    mode: str
    changes: tuple[str, ...]
    art_type: str = "icon"
    registry: str = "art"
    asset_id: str = ""
    generated: bool = False
    safe_circle: float = 0
    notification: bool = False


def master_path(name):
    return f"{SOURCES}/{name}.png"


def read_image(path):
    with Image.open(path) as artwork:
        artwork.load()
        return artwork


def write_bytes(path, data, check=False):
    if path.is_file() and path.read_bytes() == data:
        return
    if check:
        raise ValueError(f"Missing or different from the reproducible export: {path}")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


def save_image(path, artwork, file_format, check=False, **options):
    buffer = BytesIO()
    artwork.save(buffer, format=file_format, **options)
    write_bytes(ROOT / path, buffer.getvalue(), check)


def centered_mark(mark, size, width):
    height = round(mark.height * width / mark.width)
    resized = mark.resize((width, height), RESAMPLE)
    canvas = Image.new("RGBA", (size, size))
    canvas.paste(resized, ((size - width) // 2, (size - height) // 2))
    return canvas


def ground_to_ink(artwork, margin, feather):
    size = artwork.width
    ramp = Image.new("L", (size, 1))
    ramp.putdata([
        round(255 * min(1, max(0, (min(x, size - 1 - x) - margin) / feather)))
        for x in range(size)
    ])
    horizontal = ramp.resize((size, size), Image.Resampling.NEAREST)
    blend = ImageChops.darker(horizontal, horizontal.transpose(Image.Transpose.TRANSPOSE))
    return Image.composite(artwork, Image.new("RGB", artwork.size, INK), blend)


def prepare_masters(raw_directory):
    for name, raw_name in RAW_NAMES.items():
        source = raw_directory / raw_name
        if name == "icon_mark":
            launch = read_image(source)
            alpha = launch.getchannel("A")
            launch.putalpha(alpha.point(lambda value: value if value >= 8 else 0))
            mark = launch.crop(launch.getchannel("A").getbbox())
            save_image(master_path(name), centered_mark(mark, launch.width, mark.width),
                       "PNG", optimize=True)
        else:
            master = "icon_ground" if name == "icon_master" else name
            write_bytes(ROOT / master_path(master), source.read_bytes())

    mark_master = read_image(ROOT / master_path("icon_mark"))
    mark = mark_master.crop(mark_master.getchannel("A").getbbox())
    ground = read_image(ROOT / master_path("icon_ground")).resize((1024, 1024), RESAMPLE)
    ground = ground_to_ink(ground, margin=0, feather=128)
    icon = Image.alpha_composite(ground.convert("RGBA"), centered_mark(mark, 1024, 635))
    save_image(master_path("icon_master"), icon.convert("RGB"), "PNG", optimize=True)


def prepare_launch_master(raw_path):
    launch = read_image(raw_path)
    assert launch.mode == "RGBA", raw_path
    alpha = launch.getchannel("A")
    # Remove the one-level alpha noise while keeping a continuous falloff.
    launch.putalpha(alpha.point(lambda value: round(max(0, value - 1) * 255 / 254)))
    left, top, right, bottom = alpha.point(lambda value: 255 if value >= 128 else 0).getbbox()
    side = round((right - left) / .62)
    canvas = Image.new("RGBA", (side, side))
    canvas.paste(launch, (round((side - left - right) / 2), round((side - top - bottom) / 2)))
    save_image(master_path("launch_mark"), clear_invisible_rgb(canvas), "PNG", optimize=True)


def clear_invisible_rgb(artwork):
    visible = artwork.getchannel("A").point(lambda value: 255 if value else 0)
    return Image.composite(artwork, Image.new("RGBA", artwork.size), visible)


def silhouette_mark(mark):
    alpha = mark.getchannel("A")
    solid = alpha.point(lambda value: 255 if value >= 128 else 0)
    # The first opaque pixel belongs to the arc. Flood-fill its connected ridge
    # as well, leaving the separate decorative star out of this one-shape icon.
    seed_index = solid.tobytes().index(255)
    seed = (seed_index % solid.width, seed_index // solid.width)
    ImageDraw.floodfill(solid, seed, 128)
    mask = ImageChops.multiply(alpha, solid.point(lambda value: 255 if value == 128 else 0))
    white = Image.new("RGBA", mark.size, "white")
    white.putalpha(mask)
    return white.crop(mask.getbbox())


def notification_mark(silhouette, size):
    alpha = centered_mark(silhouette, size, size - 4).getchannel("A")
    binary = alpha.point(lambda value: 255 if value >= 96 else 0)
    # Tight-fit the binary silhouette so the visible width has 2 px per side
    # even when the ends of the original antialiased stroke are faint.
    cropped = binary.crop(binary.getbbox())
    cropped = cropped.resize((size - 4, cropped.height), Image.Resampling.NEAREST)
    padded = Image.new("L", (size, size))
    padded.paste(cropped, (2, (size - cropped.height) // 2))
    white = Image.new("RGBA", (size, size), "white")
    white.putalpha(padded)
    return white


def centered_cover(painting):
    # The window center on the generated square is at (627, 649).
    return painting.resize((1024, 1024), RESAMPLE, box=(27, 49, 1227, 1249))


def build_exports(check, scene_rows):
    painting_changes = {
        "rain_observatory": ("Preserved the generated landscape PNG at native resolution.",),
        "aria_studio": ("Preserved the generated landscape PNG at native resolution.",),
        "play_feature": ("Preserved the generated feature painting at native resolution.",),
        "cover_world": ("Preserved the newly composed square painting at native resolution.",),
        "icon_ground": ("Preserved the generated ink and halo plate at native resolution.",),
        "launch_mark": (
            "Regenerated the launch artwork from the original mark with a feathered bloom and a clear alpha perimeter.",
            "Removed one alpha level of noise and centered the native painting without resizing on a 1640×1640 transparent canvas.",
            "Cleared hidden RGB in fully transparent pixels.",
        ),
        "icon_mark": (
            "Trimmed stray alpha below 8/255 and centered the native-resolution mark on a square transparent PNG.",
        ),
        "icon_master": (
            "Resized the generated halo plate to 1024 square and blended its perimeter to #07080E.",
            "Composited the original generated icon mark at 635 pixels wide and centered it before lossless RGB encoding.",
        ),
    }
    entries = [
        Entry(master_path(name), name, title, *MASTER_SPECS[name], painting_changes[name],
              art_type="master", registry="Source master", generated=name != "icon_master")
        for name, title in MASTER_TITLES.items()
    ]

    def export(path, artwork, master, title, changes, *, art_type="icon", registry="art",
               asset_id="", safe_circle=0, notification=False, **options):
        file_format = {".png": "PNG", ".webp": "WEBP", ".ico": "ICO"}[Path(path).suffix]
        if file_format == "PNG":
            options.setdefault("optimize", True)
        save_image(path, artwork, file_format, check, **options)
        entries.append(Entry(path, master, title, artwork.size, artwork.mode, changes,
                             art_type, registry, asset_id, safe_circle=safe_circle,
                             notification=notification))

    rain = read_image(ROOT / master_path("rain_observatory"))
    aria = read_image(ROOT / master_path("aria_studio"))
    for slug, artwork, registry, asset_id in (
        ("rain_observatory", rain, "art", "world.rain-observatory.art"),
        ("aria_studio", aria, "track_art", "track.goldberg-aria.art"),
    ):
        export(f"assets/art/{slug}.webp", ImageOps.fit(artwork, (1600, 900), RESAMPLE),
               slug, MASTER_TITLES[slug], ("Fitted to 1600×900 with a sub-pixel aspect trim; encoded RGB WebP at quality 88.",),
               art_type="art", registry=registry, asset_id=asset_id, quality=88, method=6)

    for slug, row in scene_rows.items():
        source = master_path(slug)
        artwork = read_image(ROOT / source)
        assert artwork.width >= 1600 and artwork.height >= 900, source
        changes = ["Preserved the generated landscape PNG at native resolution."]
        if slug == "rain_terrace":
            changes.insert(0, "Refined the initial painting with empty planters and softer moonlight.")
        if slug == "wind_field":
            changes.insert(0, "Refined the initial painting with a diffuse cloud break over the wind-bent grass.")
        entries.append(Entry(
            source, slug, row["title"], artwork.size, "RGB", tuple(changes),
            art_type="master", registry="Source master", generated=True,
        ))
        export(
            row["file"], ImageOps.fit(artwork, (1600, 900), RESAMPLE), slug, row["title"],
            ("Center-fitted the native painting to 1600×900 and encoded opaque RGB WebP at quality 88.",),
            art_type="art", registry="scene_art", asset_id=row["id"], quality=88, method=6,
        )

    icon_mark = read_image(ROOT / master_path("icon_mark"))
    mark = icon_mark.crop(icon_mark.getchannel("A").getbbox())
    silhouette = silhouette_mark(mark)
    icon = read_image(ROOT / master_path("icon_master"))

    def opaque_icon(path, size, title, changes=None, **options):
        if changes is None:
            changes = (f"Rendered the full-bleed icon master to {size}×{size} opaque RGB PNG.",)
        export(path, icon.resize((size, size), RESAMPLE), "icon_master", title, changes, **options)

    adaptive = f"{ANDROID}/mipmap-xxxhdpi"
    export(f"{adaptive}/ic_launcher_foreground.webp", centered_mark(mark, 432, 242),
           "icon_mark", "Android adaptive foreground",
           ("Centered the painted mark within the 285 px safe circle; encoded lossless transparent WebP.",),
           asset_id="mark.d311ed3c6ebe", safe_circle=285, lossless=True, method=6)
    for density, size in zip(DENSITIES, (48, 72, 96, 144, 192)):
        opaque_icon(f"{ANDROID}/mipmap-{density}/ic_launcher.png", size,
                    f"Android legacy launcher {density}")

    export(f"{adaptive}/ic_launcher_monochrome.png", centered_mark(silhouette, 432, 242),
           "icon_mark", "Android themed icon",
           ("Isolated the connected dome and ridge and recolored it flat white on transparent PNG within the 285 px safe circle.",),
           safe_circle=285)
    for density, size in zip(DENSITIES, (24, 36, 48, 72, 96)):
        export(f"{ANDROID}/drawable-{density}/ic_stat_sonvella.png",
               notification_mark(silhouette, size), "icon_mark",
               f"Android notification icon {density}",
               ("Isolated the connected dome and ridge, rasterized pure-white pixels with binary alpha, and used 2 px minimum padding.",),
               notification=True)

    ios_app_icons = f"{IOS}/AppIcon.appiconset"
    for points, scales in (
        ("20", (1, 2, 3)), ("29", (1, 2, 3)), ("40", (1, 2, 3)),
        ("60", (2, 3)), ("76", (1, 2)), ("83.5", (2,)), ("1024", (1,)),
    ):
        for scale in scales:
            size = round(float(points) * scale)
            label = "Apple marketing and iOS App Store icon" if size == 1024 else f"iOS app icon {points} pt @{scale}x"
            opaque_icon(f"{ios_app_icons}/Icon-App-{points}x{points}@{scale}x.png", size, label)

    mac_icon = Image.new("RGB", (1024, 1024), INK)
    mac_icon.paste(icon.resize((925, 925), RESAMPLE), (49, 49))
    mac_icon = ground_to_ink(mac_icon, margin=99, feather=105)
    for size in (16, 32, 64, 128, 256, 512, 1024):
        export(f"{MACOS}/app_icon_{size}.png", mac_icon.resize((size, size), RESAMPLE),
               "icon_master", f"macOS app icon {size} px",
               ("Reduced the mark to 56% width, preserved an opaque 100 px ink margin at 1024, and scaled the result.",),
               registry="macos_art")

    windows_frames = [
        centered_mark(mark, size, round(size * .80)) if size in (16, 24)
        else icon.resize((size, size), RESAMPLE).convert("RGBA")
        for size in ICO_SIZES
    ]
    export("windows/runner/resources/app_icon.ico", windows_frames[-1], "icon_master",
           "Windows multi-size application icon",
           ("Packed seven independent frames. The 16 and 24 px frames use the original transparent icon_mark.png source.",),
           sizes=[(size, size) for size in ICO_SIZES], append_images=windows_frames[:-1])

    export("web/favicon.png", centered_mark(mark, 32, 26), "icon_mark", "Web favicon",
           ("Rendered just the painted mark on transparent PNG.",))
    for size in (192, 512):
        opaque_icon(f"web/icons/Icon-{size}.png", size, f"Web app icon {size} px")
        opaque_icon(f"web/icons/Icon-maskable-{size}.png", size,
                    f"Web maskable icon {size} px",
                    ("Scaled the full-bleed icon with the mark inside the centered 80% safe circle.",))

    splash_paths = [
        (f"{adaptive}/launch_image.png", 512),
        (f"{IOS}/LaunchImage.imageset/LaunchImage.png", 168),
        (f"{IOS}/LaunchImage.imageset/LaunchImage@2x.png", 336),
        (f"{IOS}/LaunchImage.imageset/LaunchImage@3x.png", 504),
    ]
    launch = read_image(ROOT / master_path("launch_mark"))
    for path, size in splash_paths:
        resized = clear_invisible_rgb(launch.resize((size, size), RESAMPLE))
        export(path, resized, "launch_mark",
               f"{'Android' if size == 512 else 'iOS'} launch mark {size} px",
               ("Downsampled the entire transparent master, preserving the bloom and clear perimeter with zero RGB at zero alpha.",))

    export("store/play_icon_512.png", icon.resize((512, 512), RESAMPLE).convert("RGBA"),
           "icon_master", "Google Play listing icon",
           ("Scaled the full-bleed icon within the 80% safe circle; encoded 32-bit RGBA PNG with every alpha sample fully opaque.",))
    feature = read_image(ROOT / master_path("play_feature"))
    export("store/play_feature_1024x500.png", ImageOps.fit(feature, (1024, 500), RESAMPLE),
           "play_feature", "Google Play feature graphic",
           ("Fitted the native painting to 1024×500 with a sub-pixel aspect trim; encoded opaque RGB PNG.",),
           art_type="art")
    square = read_image(ROOT / master_path("cover_world"))
    export("assets/art/cover_world.webp", centered_cover(square), "cover_world",
           "Rain Observatory media-session cover",
           ("Reframed the separately generated square painting around its lit window and encoded 1024×1024 RGB WebP at quality 88.",),
           art_type="art", asset_id="world.rain-observatory.media-art", quality=88, method=6)
    return entries


def alpha_diameter(alpha, cutoff=8):
    half = alpha.width / 2
    return 2 * max((hypot(x + .5 - half, y + .5 - half)
                    for y in range(alpha.height) for x in range(alpha.width)
                    if alpha.getpixel((x, y)) >= cutoff), default=0)


def validate(entries):
    for entry in entries:
        path = ROOT / entry.file
        with Image.open(path) as artwork:
            wanted_format = {".png": "PNG", ".webp": "WEBP", ".ico": "ICO"}[path.suffix]
            assert (artwork.format, artwork.size, artwork.mode) == (
                wanted_format, entry.size, entry.mode), entry.file
            if artwork.format == "PNG":
                assert "transparency" not in artwork.info, entry.file
            if artwork.mode == "RGBA":
                alpha = artwork.getchannel("A")
                if entry.file == "store/play_icon_512.png":
                    assert alpha.getextrema() == (255, 255) and path.stat().st_size < 1_000_000, entry.file
                elif artwork.format != "ICO":
                    assert alpha.getextrema()[0] == 0 and alpha.getextrema()[1] > 240, entry.file
                if entry.master == "launch_mark":
                    left, top, right, bottom = alpha.getbbox()
                    clear_margin = min(left, top, artwork.width - right, artwork.height - bottom)
                    assert clear_margin >= artwork.width * .12, (entry.file, clear_margin)
                    core = alpha.point(lambda value: 255 if value >= 128 else 0)
                    inner_left, inner_top, inner_right, inner_bottom = core.getbbox()
                    bloom = min(inner_left - left, inner_top - top, right - inner_right, bottom - inner_bottom)
                    assert bloom >= artwork.width * .02, (entry.file, bloom)
                    assert .60 <= (inner_right - inner_left) / artwork.width <= .64, entry.file
                if entry.safe_circle:
                    assert alpha_diameter(alpha, cutoff=1) <= entry.safe_circle, entry.file
                if entry.notification:
                    assert set(alpha.getdata()) == {0, 255}, entry.file
                    assert all(channel.getextrema() == (255, 255)
                               for channel in artwork.convert("RGB").split()), entry.file
                    left, top, right, bottom = alpha.getbbox()
                    assert left == artwork.width - right == 2, entry.file
                    assert min(top, artwork.height - bottom) >= 2, entry.file
            if artwork.format == "ICO":
                assert artwork.ico.sizes() == {(size, size) for size in ICO_SIZES}, entry.file
                for size in ICO_SIZES:
                    frame = artwork.ico.getimage((size, size))
                    alpha_range = frame.getchannel("A").getextrema()
                    if size in (16, 24):
                        assert alpha_range[0] == 0 and alpha_range[1] >= 200, (entry.file, size)
                    else:
                        assert alpha_range == (255, 255), (entry.file, size)

    source = read_image(ROOT / master_path("icon_mark"))
    mark = source.crop(source.getchannel("A").getbbox())
    color_alpha = centered_mark(mark, 1024, 635).getchannel("A")
    assert alpha_diameter(color_alpha, cutoff=1) <= 1024 * .80
    mac = read_image(ROOT / MACOS / "app_icon_1024.png")
    for margin in ((0, 0, 1024, 100), (0, 924, 1024, 1024),
                   (0, 100, 100, 924), (924, 100, 1024, 924)):
        assert mac.crop(margin).getextrema() == ((7, 7), (8, 8), (14, 14))
    assert (ROOT / f"{IOS}/AppIcon.appiconset/Icon-App-1024x1024@1x.png").read_bytes() == (
        ROOT / master_path("icon_master")).read_bytes()


def registry_row(entry, hashes, scene_rows):
    original = master_path(entry.master)
    scene = scene_rows.get(entry.master)
    if scene:
        prompt = SCENE_STYLE + "\n\n" + SCENE_PROMPTS[entry.master]
        if entry.master in SCENE_REFINEMENTS:
            prompt += "\n\nRefinement with the initial scene as reference\n" + SCENE_REFINEMENTS[entry.master]
    else:
        prompt_key = "icon_master" if entry.master == "icon_ground" else entry.master
        prompt = PROMPTS[prompt_key]
    if entry.master == "icon_master":
        prompt += "\n\nComposited mark generation prompt\n" + PROMPTS["icon_mark"]
    if entry.master == "cover_world":
        prompt += "\n\nRefinement with the initial square painting as reference\n" + COVER_REFINEMENT_PROMPT
    kind = "art" if entry.art_type in ("art", "master") else "icon"
    if scene:
        category, subcategory = scene["category"], scene["subcategory"]
    elif entry.master == "aria_studio":
        category, subcategory = "Track covers", "Piano"
    elif entry.master in ("rain_observatory", "cover_world"):
        category, subcategory = "Visual Worlds", "Alpine observatory"
    elif entry.master in ("play_feature",) or entry.file.startswith("store/"):
        category, subcategory = "Store artwork", "Google Play"
    else:
        category, subcategory = "Sonvella brand", "Launcher and splash"
    prefix = "master" if entry.art_type == "master" else "mark"
    row = {
        "id": entry.asset_id or f"{prefix}.{sha256(entry.file.encode()).hexdigest()[:12]}",
        "title": entry.title,
        "kind": kind,
        "category": category,
        "subcategory": subcategory,
        "file": entry.file,
        "originalFile": original,
        "originalSha256": hashes[original],
        "sha256": hashes[entry.file],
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
        "acquired": ACQUIRED,
        "verified": None,
        "modifications": list(entry.changes),
        "model": "OpenAI built-in image generation (model identifier not exposed)",
        "version": None,
        "prompt": prompt,
        "seed": None,
        "qualityReview": "pending",
        "reviewer": "pending",
        "restrictions": ["Publisher review pending before commercial distribution."],
        "placeholder": False,
    }
    if entry.registry == "scene_art":
        row.update(slot=scene["slot"], status="delivered")
    return row


def write_manifest(entries, check, scene_rows):
    hashes = {entry.file: sha256((ROOT / entry.file).read_bytes()).hexdigest()
              for entry in entries}
    lines = [
        "# Sonvella artwork manifest",
        "",
        "Source for every image · generated by Codex for Sonvella, owner-commissioned, original.",
        "",
        "Image paths and registry fields are relative to this staging folder. Registry target names",
        "refer to `assets/registry/<name>.json` after approval. Source-master rows document the",
        "production inputs. The Apple marketing icon is the same file as the iOS 1024 px icon.",
        "The adaptive foreground WebP replaces the registry's previous PNG path and retains its ID.",
        "Scene rows marked delivered describe staged exports for publisher review.",
        "",
        "Run `python art/codex/build_art.py` from the project root to rebuild the exports and this",
        "manifest, or add `--check` to verify them byte for byte. See the",
        "[generation and validation evidence](content/provenance/visual-production.md).",
        "",
        "| File | Pixel size | How it was made | Registry target | Registry template row |",
        "| --- | --- | --- | --- | --- |",
    ]
    for entry in sorted(entries, key=lambda item: item.file):
        dimensions = f"{entry.size[0]}×{entry.size[1]}"
        master = master_path(entry.master)
        if entry.file.endswith(".ico"):
            dimensions = ", ".join(f"{size}×{size}" for size in ICO_SIZES)
        if entry.generated:
            method = "Generated with OpenAI image generation."
            if entry.master == "launch_mark":
                method += " Repainted the original mark with a soft alpha bloom."
            if entry.master == "icon_mark":
                method += " Retained as the source of the existing icon exports."
        elif entry.file == master_path("icon_master"):
            method = "Composited from generated `icon_ground.png` and `icon_mark.png` masters."
        else:
            method = f"Derived from `{master}`."
            if entry.file.endswith(".ico"):
                method += " The two smallest frames use `icon_mark.png`."
        row = json.dumps(registry_row(entry, hashes, scene_rows), ensure_ascii=False).replace("|", r"\u007c")
        lines.append(f"| [`{entry.file}`]({entry.file}) | {dimensions} | {method} | {entry.registry} | `{row}` |")
    write_bytes(ROOT / "MANIFEST.md", ("\n".join(lines) + "\n").encode("utf-8"), check)


def main():
    parser = ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--prepare-masters", type=Path, metavar="IMAGEGEN_DIRECTORY",
                      help="stage the original item 1–16 outputs and make the icon masters")
    mode.add_argument("--prepare-launch-master", type=Path, metavar="IMAGEGEN_PNG",
                      help="stage the revised launch PNG and preserve the painted bloom")
    mode.add_argument("--check", action="store_true",
                      help="verify existing exports and manifest without writing files")
    args = parser.parse_args()
    if args.prepare_masters:
        prepare_masters(args.prepare_masters)
    if args.prepare_launch_master:
        prepare_launch_master(args.prepare_launch_master)
    registry_path = ROOT.parents[1] / "assets/registry/scene_art.json"
    registry_rows = json.loads(registry_path.read_text(encoding="utf-8"))["assets"]
    by_slug = {Path(row["file"]).stem: row for row in registry_rows}
    scene_rows = {slug: by_slug[slug] for slug in SCENE_PROMPTS}
    entries = build_exports(args.check, scene_rows)
    validate(entries)
    write_manifest(entries, args.check, scene_rows)
    master_count = sum(entry.art_type == "master" for entry in entries)
    print(f"Verified {len(entries)} image files ({master_count} source masters, "
          f"{len(entries) - master_count} exports) and manifest.")


if __name__ == "__main__":
    main()
