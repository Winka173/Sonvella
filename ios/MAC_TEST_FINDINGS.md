# Sonvella: Mac session findings (2026-11-29)

## Done on the Mac

- The raw sources were copied from the USB with rsync; `content/sources/catalog-intake/opengameart` came from `sonvella-sources-opengameart.zip` (816 files).
- `content_release.py --plan content/release-plan.json --apple-archives` passes (983 assets; every `originalFile` digest matches). Plan dir on the Mac: `build/store-content/1a8c5bbeb3770b54` (Apple `.aar` packs built).
- Registry fix pushed in b089aa1: 8 entries `oga-rain-loopable-1..4` (and `-mp3-alternate`) had the titles "1".."4" -> "Rain Loopable N" / "(MP3 alternate)". Please also make `tools/audio/plan_release.py` stop producing numeric-only titles (the source files are named `1.ogg`..`4.ogg`).
- `configure_apple_store.rb ios <plan> group.studio.sonvella.sonvella.content` ran OK (output not committed).
- Note: the USB copy of `content/source-manifest.json` and some provenance JSON files are OLDER than git (e.g. "1" instead of "Space portal 1"), so they were restored from git after the rsync.

## BLOCKER: `tools/project/build.py ios --store-plan <plan>` fails the asset gate (K12)

AGENTS.md forbids bypassing the gate for a store artifact, so the iOS build is stopped until these are registered:

- Unregistered bundle assets (15): `assets/art/` journey_approach, journey_dome, journey_clearing, ritual_focus, ritual_journey, ritual_breathe, rain_roof, rain_outdoor, rain_gutter, rain_roof_gutter, rain_window, rain_terrace, wind_field, cover_world (`.webp`), and others in the same log.
- Unregistered platform image: `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_monochrome.png`.
- `scene_art.json`: "Missing modification history" on scene rows, e.g. `scene.ritual.breathe.art`, `scene.ritual.journey.art`, `scene.journey.approach.art`, `scene.journey.dome.art`, `scene.journey.clearing.art`.
  Reproduce: `python3 tools/project/build.py ios --store-plan <plan-dir>` (or run `tools/audio/validate.py`).
  After the fix is pushed, the Mac runs: `git pull`, then `build.py ios --store-plan build/store-content/1a8c5bbeb3770b54`, `flutter build ipa --release --obfuscate --split-debug-info=build/symbols --build-number=8`, upload, and rename the ASC version 0.2.1 -> 0.2.4.

## Windows session 2026-11-29: status

- K12 asset gate: fixed in 417ec87. The 13 scene pictures, the media cover, the adaptive foreground (`.webp`) and the themed icon now have registry rows with their modification history, taken from `content/provenance/visual-manifest.md`; the file digests were checked. Credits were regenerated. `plan_release.py` now refuses a numeric-only title, and the source manifest names Rain Loopable 1-4.
- `validate.py` (development) passes: 1100 assets.
- Still blocking `build.py ios --store-plan` (`validate.py --release`): about 110 artwork rows (launcher/macOS icons, 50 pack covers, scene pictures, track art) are `commercialUse/redistribution/licenseReview/qualityReview: pending`. Approving them is the owner's decision, like D20 for the audio. Do not edit these fields on the Mac. Once the owner approves on Windows and it is pushed: `git pull`, then rerun step 1 of `MAC_AGENT_SUBMIT.md` from `build.py`.
- Artwork approval: the owner approved all 104 artwork rows for release (D30, 2026-11-29). `validate.py --release` now passes (1100 assets). On the Mac: `git pull`, then `build.py ios --store-plan build/store-content/1a8c5bbeb3770b54`, `flutter build ipa ... --build-number=8`, upload, and rename the ASC version 0.2.1 to 0.2.4.
