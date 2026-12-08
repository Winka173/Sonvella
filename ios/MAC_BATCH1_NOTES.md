# Mac: listening batch 1 (12 new sounds), 08/12/2026

Android is done on Windows: AAB 0.2.8 (12), catalog version 2, uploaded to the internal test track. iOS needs the same catalog on the Mac.

1. `git pull` (branch `release-pack-1208`, or main once merged). The registry (`assets/registry/audio.json`), `content/release-plan.json` (version 2) and 12 import profiles are in git.
2. Plug in the USB stick and copy its `content/` folder over the checkout (same relative paths; all of it is git-ignored): 12 FLACs in `content/distribution/`, their source WAVs in `content/sources/catalog-intake/`, and the licence pages in `content/provenance/catalog-intake/` (about 513 MB). Nothing else is needed: the other 983 sounds were already on the Mac.
3. `python3 tools/audio/content_release.py --plan content/release-plan.json --apple-archives --previous <previous catalog.json>`: it should report 995 assets and the 12 added ids; every `originalFile` digest must match.
4. `python3 tools/project/build.py ios --store-plan build/store-content/<new plan dir>` with Flutter 3.50.1, then upload the new Apple asset packs (the 12 sounds sit in existing premium packs: asmr_textures, nature_ocean_water, nature_rain, nature_forest_jungle_2, nature_birds_animals, cozy_transportation, cozy_home) and the IPA.
5. `tools/research/dependency_audit.py` now recognises the MPL-2.0 licence of `dbus` (a Linux-only transitive package). Review that decision.

Not in this batch: Sonvella Pro (saved-mix limit, sleep programs) is on branch `sonvella-pro-1208`, not merged. Sounds were approved by the owner for the whole batch without per-track listening; four need a careful listen later (forest_dawn_bed, cave_water_drops, anchored_cabin, kettle_boiling).
