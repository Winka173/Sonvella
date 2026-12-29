# Sonvella artwork candidate evidence

## Production

Sonvella commissioned this original artwork on 2026-11-28. Codex used the built-in OpenAI image generation tool for the six source images. Its output exposed neither a model identifier nor a seed. The generation used no third-party imagery, fonts, logos, real people, or external API calls. The PNG masters preserve the paintings at native resolution.

The cover was painted as a square and refined with the original generated square as its reference. The reference PNG SHA-256 is `5cbd98726388605617a4138495bce158017d751215b8e8c1143443fe69e103a8`. The final export centers the window with a small trim. The icon and launch mark use the same painted dome, ridge and copper star. The opaque icon master composites that mark onto the separately generated ink and halo plate. The Android white silhouettes use the connected dome and ridge from the same source.

The [manifest](../../MANIFEST.md) contains the exact prompts, SHA-256 hashes, master links and processing notes per image. Preserve this evidence alongside prior visual-production entries when integrating the approved artwork.

## Items 1–16 verification

- **Tested** for the staging package on Windows with Python 3.11.5 and Pillow 10.0.1. The package contains 56 image files across items 1–16, including 7 lossless production PNGs and 49 exports. The script checks the sizes, formats, alpha, padding, icon masks and reproducibility.
- The occupied diameter of each Android adaptive layer is 268.78 px within the 285 px safe circle. The Play icon is 205,087 bytes and carries a fully opaque 32-bit RGBA PNG. The Windows ICO has all seven frames, with transparent mark-only frames at 16 and 24 px. The macOS 1024 px frame has a 100 px ink margin on all four sides.
- The staging filenames match the current 15 iOS icons, 3 iOS launch images, 7 macOS icons and 4 Web manifest icons. Codex inspected the two landscape paintings in the app's documented square and disc crops, the small icons, the feature graphic and the centered lock-screen cover. Platform runtime rendering and human art review are pending.
- License, commercial use, redistribution, and quality review are pending publisher approval. The artwork, prompts, manifest and production script are staged for owner review.

## Section F and revised splash production

The 13 section F paintings were made individually with built-in OpenAI image generation. The references were the two staged masters, Rain Observatory (`e014588e09ae6a211dc3deebb7516d85439d2cb7db07030fe58dbce80d454e3b`) and Aria Studio (`fa661bdd82d25705aa762dc7262475a06eca56855c33712ca823d047f0f9e2b6`). The final terrace edit used the initial terrace painting (`dbd378503a48b5f20b39e2900e18a64693b9aeee84562bfe837b7e53bf6db057`). The final wind edit used the initial wind painting (`51c1772d4fadb7e16886fc4bbca27250c487ea8c96828a29cb2563fa43a0b5fe`). The manifest records the original and refinement prompts.

The 13 opaque scene masters retain the native 1672×941 RGB PNGs. Pillow center-fits each to 1600×900 and encodes WebP at quality 88. The scene registry rows retain the IDs and slots in `assets/registry/scene_art.json`, with delivery status for the staged review copy.

The new splash art was generated using the old mark (`44747f11106505eff71110a732c3dae07440f298931d491c6d0ed86c1055c1f5`) as a reference. The master centers the generated paint at native pixel density on a 1640×1640 RGBA canvas. Preparation removes one level of alpha noise and clears RGB where alpha is zero. The Android and iOS output sizes use the full canvas so the glow can taper to zero on every side. The old source is archived as `content/artwork_sources/icon_mark.png` so its dependent icon exports reproduce the existing files.

### Staging verification

- **Tested** on Windows with Python 3.11.5 and Pillow 10.0.1. The staged package has 83 image files and one manifest record per image. Each record's file and source hashes matched, and each of the 13 staged scene records matched its planned registry ID and slot.
- Codex inspected each scene export at full frame, in the center square and in the moon-disc crop with a 5 percent zoom and 15 px horizontal drift. Codex inspected all four splash sizes composited over ink and neutral gray. The splash alpha reaches zero with a clear band of 84 px at Android 512, and 28, 55 and 82 px at iOS 168, 336 and 504. The master has a clear band of 264 px.
- SHA-256 comparison against the 56 earlier image files found changes to the launch master and four splash sizes only. The prior mark source was preserved byte for byte under its archival path.
- Human art and publisher approval remain pending. Live app and platform rendering were outside this staging pass.

## Integration checkpoint

After approval, copy the renditions into the paths in the manifest and apply the matching registry rows. The adaptive WebP supersedes the previous PNG registry path under its existing ID. The Apple marketing icon shares the iOS 1024 px file. Keep the source PNGs and generated evidence out of the distribution bundle.

At integration, set the Android launcher and Web manifest ground to `#07080E`. Reference the monochrome layer in the Android adaptive icon XML, enable the centered launch bitmap on an ink background, and wire the media notification and `MediaItem.artUri` to their respective artwork. The main world media cover satisfies item 16. Per-layer media covers are optional.

## Pack covers for the 50-pack library

Codex used built-in OpenAI image generation to paint one owner-commissioned original for each slot in the release plan. Rain Observatory and Aria Studio guided the first pass, using the exact references recorded above. Selected pack paintings served as style references in refinements. The tool did not expose a specific model identifier or seed. The [pack manifest](pack-covers.md) records each selected prompt and WebP hash, and the rows in `assets/registry/art.json` record both file hashes.

- **Tested** for the Windows staging package using Python 3.11.5, Pillow 10.0.1 and libwebp 1.3.2. The preparation script center-fits the generated paintings to lossless 1600×900 RGB PNG masters and encodes the matching opaque WebPs at quality 88. Verification checks every file and matches all 50 slots against both the brief and the release plan.
- Codex inspected the covers in wide and center-square grids, including the repeated themes. The review grid followed the brief order. Publisher art and rights review are pending, the covers ship in 0.2.1 (`assets/art/pack_*.webp`, prompts in [pack-covers.md](pack-covers.md)).

## Sound scene pictures (28 December 2026)

Ten owner-commissioned originals, one for each sound scene (`assets/art/scene_*.webp`), painted by Codex with its built-in image generation after the shared style in [the art brief](../../docs/ART_BRIEF.md), with shipped pack covers as style references. Codex chose the ten finals; its usage limit ended the run before the export, so the masters were cropped to the middle 88 percent, scaled to 1600x900 and encoded by script. Prompts and hashes are in `assets/registry/art.json`. Checked as a 3:4 card and as a round moon. Publisher art and rights review is pending.

## Tall paintings and painted figures (29 December 2026)

Twenty-seven upright paintings (`assets/art/tall/`), the moon, the lotus parts, the candle, its flame and three empty-state pictures were painted on our own computer with Z-Image-Turbo (Tongyi-MAI, Alibaba; model licence: Apache License 2.0, https://huggingface.co/Tongyi-MAI/Z-Image-Turbo). No picture, font, logo or real person was given to the model; prompts, seeds and hashes are in `assets/registry/art.json`. Cut-outs were taken off their dark ground with BiRefNet (MIT licence) and by hand. The movement maps in `assets/art/maps/` are our own data and are never shown.

The owner handed the choice of art to the main session (28 to 29 December 2026: "approve it all yourself"), so these rows are marked as approved by delegation. They were looked at one by one; pictures with a stray figure, a paper edge or a wrong object were painted again.
