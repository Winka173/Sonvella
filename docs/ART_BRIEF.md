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

## Count

16 deliverables: 2 paintings (items 1 and 2), the icon master and its 8 platform sets (items 3 to 11), the splash (12), 3 store graphics (13 to 15) and 1 recommended cover (16). They expand to the 38 icon renditions already in the registry (31 in `art.json` and 7 in `macos_art.json`) plus the splash, monochrome and notification files above.

## Stand-in files that are local only

These exist only in the worktree so builds and tests run. They are git-ignored (`/assets/art/`, `*.webp`, `*.png`, `*.wav`) and are not shipped art:

- `assets/art/rain_observatory.webp` and `assets/art/aria_studio.webp` (1600x900 each)
- `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.webp` and `ic_launcher_foreground.webp`
- `assets/audio/*.wav` (eight recordings; audio, not art)

The iOS, macOS, web and Windows icon files named by the registry are not in the repo at all.
