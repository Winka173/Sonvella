# Art brief for Codex

Codex draws every image in the app. This lists all of them: what the code loads today, and what the stores and platforms need but the repo does not yet hold. Nothing here is audio.

## Delivery rules

- Write outputs to `art/codex/<target path>` first, mirroring the repo path (for example `art/codex/assets/art/rain_observatory.webp`). Do not write into `assets/`, `android/`, `ios/`, `macos/`, `web/` or `windows/`. The owner reviews, then the files are copied to the target path.
- Keep the lossless PNG master of every painting next to it (`art/codex/content/artwork_sources/<name>.png`). Binary images are git-ignored (`*.png`, `*.webp`, `/assets/art/`), so they are tracked through the registry hashes, not Git.
- Each shipped file needs a registry row. Paintings go in `assets/registry/art.json` (track covers in `assets/registry/track_art.json`, macOS icons in `assets/registry/macos_art.json`). The format is described in `docs/ASSET_REGISTRY.md`; there is no JSON schema file, so copy the template row below. Fill `sha256` and `originalSha256` from the real files, keep the full `prompt`, set `sourceType`, `author`, `model` and `acquired` honestly, and leave `commercialUse`, `redistribution`, `licenseReview` and `qualityReview` as `"pending"` for the owner. Add the evidence note to `content/provenance/visual-production.md`.
- Derived renditions (all sizes of one icon) are produced from one master by script; the registry lists each rendition file with the master as `originalFile`.

### Registry template row

```json
{
  "id": "world.<slug>.art",
  "title": "<title>",
  "kind": "art",
  "category": "Visual Worlds",
  "subcategory": "<short scene name>",
  "file": "assets/art/<name>.webp",
  "originalFile": "content/artwork_sources/<name>.png",
  "originalSha256": "<sha256 of the PNG master>",
  "sha256": "<sha256 of the shipped file>",
  "sourceType": "AI-generated",
  "sourceUrl": null,
  "author": "Sonvella / Codex",
  "license": "LicenseRef-Sonvella-Original",
  "licenseEvidence": "content/provenance/visual-production.md",
  "commercialUse": "pending",
  "redistribution": "pending",
  "licenseReview": "pending",
  "attributionRequired": false,
  "attribution": null,
  "acquired": "<YYYY-MM-DD>",
  "verified": null,
  "modifications": ["<what was cropped, scaled or encoded>"],
  "model": "<model name>",
  "version": null,
  "prompt": "<full prompt>",
  "seed": null,
  "qualityReview": "pending",
  "reviewer": "pending",
  "restrictions": ["Publisher review pending before commercial distribution."],
  "placeholder": false
}
```

## Shared style

Mood: a quiet night sky over a sheltered place. Deep navy and ink ground, soft moonlight, rain seen as long cool skeins, one warm lit window as the only warmth. Quiet painterly scenes with large simple shapes, tactile brush and light film grain; peaceful, never dramatic.

Rules for every image: no text, letters or numbers; no logos or brands; no people's faces (no people at all is safest); original work only, no copying of existing artwork or a living artist's style; no borders or graphic panels; no stock-photo look.

Colour tokens from `lib/design.dart` (stay inside this palette):

| Token | Hex | Role |
|---|---|---|
| background | `#07080E` | app ground, darkest sky, splash colour |
| surface | `#10121A` | cards |
| raised | `#1C1F2B` | raised panels |
| line | `#2E3242` | hairlines |
| paper | `#F4EFE6` | moonlight, text |
| soft | `#BEBACB` | secondary text |
| faint | `#A09CB0` | tertiary text |
| mint | `#B9D8CB` | world accent |
| amber | `#F2D3A0` | warm window and piano accent |
| rain | `#9CC4EA` | rain accent |
| wind | `#A6D8C0` | wind accent |
| piano | `#F0C78E` | piano accent |

Known mismatch to fix when the icons are swapped in: `android/app/src/main/res/values/brand.xml` (`launcher_background` `#15231F`) and `web/manifest.json` (`#101715`) still use an older green-black. Move both to `#07080E`.

## A. Artwork the code loads

### 1. Rain Observatory (the world)
- Path: `assets/art/rain_observatory.webp` (`artPath` in `lib/design.dart`, registered in `assets/registry/art.json`, listed in `pubspec.yaml`).
- Size and format: 1600x900 WebP (quality about 88), RGB, **opaque**. Keep the PNG master.
- Shows: the whole recorded world. A small alpine observatory with a patinated copper dome and one honey-lit reading room slightly right of centre; a rain-wet hillside, stepping stones, a terrace and a tiled roof with a gutter running water, near-black fir silhouettes, receding spruce ridges, evening mist, a small break of pale moonlight beyond the dome. The scene ties to the sounds `rain_window`, `rain_roof`, `roof_gutter`, `rain_gutter_close`, `rain_terrace` and `mountain_air`.
- Use: shared by three layers (world, rain, wind). It is drawn as a round **moon disc**: `ClipOval`, scaled 1.3 about the point 25 percent below centre, so the lit window must sit in the middle of that disc. It also appears as a round cover in the player bar and as a small thumbnail with a horizontal crop (`ListeningVisual.crop`: `.42` world, `.67` rain, `-.66` wind; -1 is left edge, 1 right edge). Three different square crops of one painting must each read as a scene: observatory and window near 60 to 70 percent of the width, rain and spruce detail at the right, open field and misty ridge at the left for wind.
- Safe area: nothing important within 6 percent of any edge. The lower left stays naturally dark (text and controls sit over it).
- The existing candidate (OpenAI image generation, publisher review pending) may be replaced; its prompt in `art.json` is a good start.

### 2. Aria cover (piano)
- Path: `assets/art/aria_studio.webp` (`ariaArtPath`, registered in `assets/registry/track_art.json`).
- Size and format: 1600x900 WebP, RGB, **opaque**.
- Shows: the solo piano of the Goldberg Variations, Aria: a quiet studio at night, a grand piano with the lid half open, a single warm lamp in amber `#F2D3A0`, a moonlit window with rain. No sheet-music text.
- Use: the moon disc and cover for the piano layer, crop `.66`: the piano and lamp go right of centre.

## B. App icon family

The mark in use: an observatory dome arc, a ridge-shaped audio pulse and a copper star (drawn by `tools/project/visuals.py`). Codex may keep that mark or redraw it as a moon disc with rain-light in the same palette. One construction across all platforms, no text.

### 3. Icon master
- Path: `art/codex/content/artwork_sources/icon_master.png`, then the renditions below.
- 1024x1024 PNG, **opaque**, full-bleed square (the OS rounds it). Mark centred, about 62 percent of the width; ground `#07080E` with a faint deep-navy gradient and a soft moonlight halo.
- Use: every iOS, macOS, web, Windows and store icon below.

### 4. Android adaptive foreground
- Path: `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.webp` (the current file is local only; the registry lists a `.png` of the same name). Canvas 432x432 (draw at 1024, scale down).
- **Transparent** background. The mark stays inside the central 66 percent circle (diameter 285 px of 432), because the mask can crop to a circle. The background layer is the colour `launcher_background` in `values/brand.xml` (`#07080E`).

### 5. Android legacy launcher renditions
`mipmap-mdpi` 48, `hdpi` 72, `xhdpi` 96, `xxhdpi` 144, `xxxhdpi` 192 px, each `ic_launcher.png`, opaque, from the icon master with a circle-safe mark. They are in the registry but not in the repo.

### 6. Android themed (monochrome) icon
New: `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_monochrome.png`, 432x432, **transparent**, a single flat white shape inside the central 66 percent. Then add `<monochrome>` to `mipmap-anydpi-v26/ic_launcher.xml`.

### 7. Android notification small icon
New: `android/app/src/main/res/drawable-xxhdpi/ic_stat_sonvella.png` (also mdpi 24, hdpi 36, xhdpi 48, xxhdpi 72, xxxhdpi 96 px). **Transparent**, a pure white silhouette (moon with a ridge pulse), no grey, no gradient, 2 px padding. Used by the media notification; the launcher icon is the fallback today.

### 8. iOS app icons
`ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-<size>.png`: 20@1x/2x/3x, 29@1x/2x/3x, 40@1x/2x/3x, 60@2x/3x, 76@1x/2x, 83.5@2x, 1024@1x (App Store). Opaque, **no alpha channel**, square corners. Rendered from the master.

### 9. macOS app icons
`macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_{16,32,64,128,256,512,1024}.png`. Opaque ground with a 100 px margin on the 1024 version (the macOS template leaves room for the shadow), so the mark sits at 56 percent.

### 10. Windows icon
`windows/runner/resources/app_icon.ico`: 16, 24, 32, 48, 64, 128, 256 px in one ICO. At 16 and 24 draw the mark only (no halo).

### 11. Web icons
`web/favicon.png` 32x32 (mark only); `web/icons/Icon-192.png` and `Icon-512.png`, opaque; `web/icons/Icon-maskable-192.png` and `Icon-maskable-512.png`, full-bleed ground with the mark inside the central 80 percent safe circle. Referenced by `web/manifest.json`.

## C. Splash

### 12. Launch mark
- Android: `android/app/src/main/res/mipmap-xxxhdpi/launch_image.png`, 512x512, **transparent**, the mark alone. The commented block in `drawable/launch_background.xml` is ready for it; change its white fill to `#07080E` too.
- iOS: `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png` 168x168, `@2x` 336, `@3x` 504, **transparent**, mark alone, centred over `#07080E`.
- The mark is the icon's mark without the ground.

## D. Store graphics

### 13. Google Play icon
`art/codex/store/play_icon_512.png`: 512x512 PNG, 32-bit, under 1 MB. Full-bleed square, **opaque** (Play applies the mask). Mark within the central 80 percent. Same artwork as the icon master.

### 14. Google Play feature graphic
`art/codex/store/play_feature_1024x500.png`: exactly 1024x500, **opaque**, no alpha. No text, no device frames, no badges. The moon disc in the left third, the observatory scene dissolving into the night sky towards the right. Keep the middle 70 percent free of fine detail so cropping on narrow screens and the Play video button hide nothing.

### 15. Apple marketing icon
The 1024x1024 opaque, alpha-free PNG from item 8 (`Icon-App-1024x1024@1x.png`), also used by the App Store listing.

## E. Media-session cover (recommended, not yet wired)

### 16. Lock-screen and notification cover
`MediaItem` in `lib/media_transport.dart` has no `artUri`, so lock screens show no picture. Wanted: `assets/art/cover_world.webp`, 1024x1024, **opaque**: the Rain Observatory painted square (recomposed, not a crop), the lit window centred. One per layer is better still (`cover_rain.webp`, `cover_wind.webp`, `cover_score.webp`, same size), but one is enough to start. Safe area: the central 80 percent, since some lock screens round the corners.

## F. Scene pictures, one per recording, ritual and stage

Each rain recording, the wind, each ritual and each Sound Journey stage gets its own painting (`ArtSlot` in `lib/scene/art.dart`). Until a file is delivered the slot shows the Rain Observatory or the Aria painting at the crop listed in `ArtSlot` (the app checks the asset manifest at start, and an unreadable file also falls back), so nothing ever goes blank. The world and the piano keep items 1 and 2.

Rules shared by all thirteen:

- Size and format: 1600x900 WebP (quality about 88), RGB, **opaque**, plus the lossless PNG master at `art/codex/content/artwork_sources/<name>.png`.
- Registry: the rows already exist in `assets/registry/scene_art.json` with `"status": "planned"` and null hashes. When a file lands, fill `sha256`, `originalSha256`, `acquired`, `model`, `modifications` and the full `prompt`, and set `status` to `delivered`. (They live apart from `art.json` because `tools/project/visuals.py` rewrites that file.)
- Same world as item 1: the same observatory, copper dome, terrace, roof, gutter, field and ridges, in the shared style and palette. Each painting is one place in that world, chosen to match what the recording really is.
- **Moon-disc crop.** The stage draws the painting as a moon: the centre 900x900 square, scaled 1.3 about the point 25 percent below its centre. The visible circle is centred at (800, 476) px with a radius of 346 px. Put the focal point (the lit window, the running drops, the lamp) inside a circle of radius 250 px around (800, 476). The bar cover, the library rows and the ritual moon show the full centre square (x 350 to 1250), so that circle reads there too.
- **Safe area.** Nothing important within 6 percent of any edge. While sound plays the moon drifts very slowly (Ken Burns: up to 5 percent closer and about 15 px across), so leave quiet painting around the focal circle. A faint live layer is drawn over each picture (drops, drips, streaks, rain sheets, mist, motes), so do not paint those effects strongly into the picture; a hint of rain is enough.
- No text, people, faces, logos or borders, as everywhere.

### 17. Outdoor rain (hillside in steady rain)
- Slot `rain.outdoor`; path `assets/art/rain_outdoor.webp`, master `content/artwork_sources/rain_outdoor.png`.
- Ties to: rain_glass (Steady outdoor rain, Kresiek The Furry).
- Shows: The open hillside below the observatory in steady rain: long cool skeins slanting across a dark meadow, wet stepping stones leading up, shallow puddles holding a little moonlight. The dome is small on the ridge with its one honey-lit window just above the centre of the frame.

### 18. Terrace (concrete terrace in summer rain)
- Slot `rain.terrace`; path `assets/art/rain_terrace.webp`, master `content/artwork_sources/rain_terrace.png`.
- Ties to: rain_terrace (Summer rain on concrete, Joseph Sardin).
- Shows: The observatory's concrete terrace at night in a warm summer shower: rain bouncing off the slab in fine splashes, a low parapet and two empty planters, a wedge of honey window light lying across the wet concrete in the middle of the frame.

### 19. Window (rain running down the reading-room pane)
- Slot `rain.window`; path `assets/art/rain_window.webp`, master `content/artwork_sources/rain_window.png`.
- Ties to: rain_window (Rain against a windowpane, alxl).
- Shows: From inside the dark reading room, a tall window pane close up: a few drops running down in trails, many small beads, the night beyond softly out of focus with the pale break of moonlight. A plain wooden sill along the bottom. The running drops sit in the centre of the pane.

### 20. Roof (rain on the roof, heard from the attic)
- Slot `rain.roof`; path `assets/art/rain_roof.webp`, master `content/artwork_sources/rain_roof.png`.
- Ties to: rain_roof (Rain and a gutter heard from indoors, AderuMoro).
- Shows: Inside the attic under the tiled roof: sloping timber rafters, one small skylight streaked with rain, the cool blue of the night through it, a low amber lamp on a beam. Quiet and sheltered; the skylight is the centre of the picture.

### 21. Close gutter (drops gathering on a copper gutter)
- Slot `rain.gutter`; path `assets/art/rain_gutter.webp`, master `content/artwork_sources/rain_gutter.png`.
- Ties to: rain_gutter_close (Drops hitting a metal gutter up close, DaniloSFX).
- Shows: A close view of the dome's patinated copper gutter: drops gathering on its lip and falling, a few bright splashes where they land in the gutter, the lit window far behind as soft out-of-focus light. The gutter lip runs across the upper middle of the frame.

### 22. Roof and gutter (water sheeting off the tiles)
- Slot `rain.roof-gutter`; path `assets/art/rain_roof_gutter.webp`, master `content/artwork_sources/rain_roof_gutter.png`.
- Ties to: roof_gutter (Rain falling on a roof and into the gutter, Ogrebane).
- Shows: Outside, from terrace height: the tiled roof of the reading room in rain, water sheeting off the tiles into a gutter and down a dark downpipe, the warm window below the eave in the middle of the frame.

### 23. Field wind (mist crossing the open field)
- Slot `wind`; path `assets/art/wind_field.webp`, master `content/artwork_sources/wind_field.png`.
- Ties to: mountain_air (Field wind, open-field recording).
- Shows: The open field below the ridge: long grass bent one way by the wind, low mist banks drifting sideways, receding spruce ridges and a pale break of moonlight. No rain. The observatory, if shown, is a small silhouette towards the left third.

### 24. Focus (the reading-room desk)
- Slot `ritual.focus`; path `assets/art/ritual_focus.webp`, master `content/artwork_sources/ritual_focus.png`.
- Ties to: Rituals: Focus (work periods with breaks; piano and soft rain underneath).
- Shows: The reading-room desk at night: one warm lamp in amber, an open notebook with blank pages (no writing), a cup, a closed pencil box, the window behind with soft rain. Calm, orderly, nothing on the pages. The lamp and notebook are centred.

### 25. Breathe (the open dome slit)
- Slot `ritual.breathe`; path `assets/art/ritual_breathe.webp`, master `content/artwork_sources/ritual_breathe.png`.
- Ties to: Rituals: Breathe (gentle or box breathing).
- Shows: Inside the dome, looking up: the observing slit open to a calm patch of clear sky with a few stars, the telescope a dark silhouette, one band of moonlight across the curved wall. Still and spacious. The slit and its sky are centred.

### 26. Journey (the path up to the dome)
- Slot `ritual.journey`; path `assets/art/ritual_journey.webp`, master `content/artwork_sources/ritual_journey.png`.
- Ties to: Rituals: Sound Journey (three stages).
- Shows: The stone path winding up the wet hillside to the observatory at nightfall, the dome at the top with its lit window, mist in the hollows. An invitation to set out. The window sits at the centre, the path leads into it from the lower middle.

### 27. The approach (last steps in the rain)
- Slot `journey.approach`; path `assets/art/journey_approach.webp`, master `content/artwork_sources/journey_approach.png`.
- Ties to: Journey stage 1, The approach (rain 82 %, wind 22 %, piano 35 %).
- Shows: The last stretch of stepping stones in steady rain, close to the observatory door: the door's small window glowing honey at the centre, rain skeins in the foreground, the dome rising above out of frame.

### 28. Under the dome (piano under the copper dome)
- Slot `journey.dome`; path `assets/art/journey_dome.webp`, master `content/artwork_sources/journey_dome.png`.
- Ties to: Journey stage 2, Under the dome (piano 80 %, rain 52 %).
- Shows: Under the dome: a warm room beneath the curved copper ceiling, a grand piano with its lid half open lit by one amber lamp, rain visible on the closed slit above. Sheltered and glowing. The piano and lamp are centred.

### 29. The clearing (clouds parting over the ridge)
- Slot `journey.clearing`; path `assets/art/journey_clearing.webp`, master `content/artwork_sources/journey_clearing.png`.
- Ties to: Journey stage 3, The clearing (wind 40 %, rain 32 %).
- Shows: The rain thinning: clouds parting over the spruce ridge, the moon showing, moonlit mist drifting across the wet field, grass shining. The dome is behind at the left third. The moon break is centred.

## Count

29 deliverables: 2 paintings (items 1 and 2), the icon master and its 8 platform sets (items 3 to 11), the splash (12), 3 store graphics (13 to 15), 1 recommended cover (16) and 13 scene pictures (items 17 to 29: six rain recordings, the wind, three rituals and three journey stages). They expand to the 38 icon renditions already in the registry (31 in `art.json` and 7 in `macos_art.json`) plus the splash, monochrome and notification files above.

## Stand-in files that are local only

These exist only in the worktree so builds and tests run. They are git-ignored (`/assets/art/`, `*.webp`, `*.png`, `*.wav`) and are not shipped art:

- `assets/art/rain_observatory.webp` and `assets/art/aria_studio.webp` (1600x900 each)
- the thirteen scene pictures of section F (tinted crops of those two, so crossfades show in tests and screenshots)
- `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.webp` and `ic_launcher_foreground.webp`
- `assets/audio/*.wav` (eight recordings; audio, not art)

The iOS, macOS, web and Windows icon files named by the registry are not in the repo at all.
