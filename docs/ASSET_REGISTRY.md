# Asset registry

Each `assets/registry/{audio,art,fonts}.json` document has `schemaVersion: 1` and an `assets` array. The entries share identity, source category, upstream URL, author, rights identifier, evidence path, scope of commercial and redistribution approval, attribution, acquisition and verification dates, raw source and distribution file hashes, modification history, model/version/prompt/seed fields, restrictions, reviewer and quality state. Internally synthesized assets omit external URLs and model fields explicitly with JSON null.

Each audio entry adds its codec, channel layout, sample rate, length, loop range in frames, DSP measurements, recipe hashes and MIDI digest where applicable. Paths are project-relative. `originalFile` identifies the lossless master before distribution gain and bit-depth conversion. `file` identifies exactly what the app plays. Quality and license decisions are independent. Newly rendered audio requires a fresh decision.

| Inventory | Evidence |
|---|---|
| Active field recordings and full studio piano performance | [Machine-readable audio registry](../assets/registry/audio.json) |
| Artwork and platform renditions | [Artwork registry](../assets/registry/art.json) |
| Planned scene pictures (one per recording, ritual and journey stage; files absent, status `planned`) | [Scene artwork registry](../assets/registry/scene_art.json) |
| Font binaries and OFL evidence | [Font registry](../assets/registry/fonts.json) |
| Derived audio credit data for the app | [Sound credits](../assets/registry/sound_credits.json) |
| Full derived media inventory | [Asset credits](../assets/registry/asset_credits.json) |
| Aggregate status and listening queue bound to exact hashes | [V2 review report](evidence/audio-review-v2.json) |

After adding a row, run the common validator with `--credits` to update the generated pages' source data. The release validator verifies credits and checks each registered rendition even when multiple copies have one common master. The audio application-license list is separate from open-source library notices. [Release policy](LICENSE_POLICY.md)
