# Content catalog and production ledger

| Family | Complete target | Subcategory targets | Current development bundle |
|---|---:|---|---|
| Natural | 150 | Rain 30, thunder/storm 15, ocean/water 25, forest/jungle 25, birds/animals 25, wind/weather 20, earth/seasons 10 | 7 acquired recordings, six rain and one wind |
| Everyday/cozy | 100 | Fireplace 15, café 15, library 10, home 15, transportation 15, city/night 15, machines/fans 15 | 0 |
| Immersive/fantasy | 100 | Medieval 20, high fantasy 20, dark fantasy 15, science fiction 20, cyberpunk 15, mythology 10 | 0 |
| Noise/frequency | 80 | White 10, pink 10, brown 10, green-style 10, blue/violet 10, binaural 15, isochronic 5, ambient frequency 10 | 0 |
| ASMR/sensory | 70 | Tapping, brushing, scratching, paper/books, fabric, water drops and soft mechanical, 10 each | 0 |
| Music | 100 | Ambient 15, lo-fi 15, soft piano 10, cinematic ambient 10, medieval/Celtic 10, fantasy RPG 10, space 10, synthwave 5, Zen 5, acoustic/jazz 5, dreamscape 5 | 1 acquired classical piano performance. 0 original tracks towards the target. |

Total is 600 including music. The non-audio-file targets are 400 curated soundscapes, 50 dynamic Living Worlds, 40 journeys, 15 Infinite Music modes and 30 visual themes. The free collection targets 100 sounds including about 15 music tracks, 60 soundscapes and five dynamic worlds. The exact mode list, examples, musical profiles and entitlement constraints remain indexed in the trace matrix.

On 27 November 2026, all eight distinct audio hashes matched the registry, Web build and Android APK. All eight have archived CC0 grants and pending release reviews. The development app has one authored soundscape and one Sound Journey, with no completed dynamic Living Worlds or Infinite Music modes. Its current visual design covers the starter experience. The 30-theme catalog remains open. [License evidence](AUDIO_LICENSE_REGISTRY.md) · [V2 benchmark coverage](AUDIO_BENCHMARK_REPORT.md)

The local benchmark intake has 39 downloaded CC0 source files. Nineteen new environment candidates and 15 external music references have prepared stereo editions for audition. Including the app's environment recordings, there is a candidate for every environment slot in V2. [Source ledger](evidence/benchmark-source-intake.json)

The expanded source archive has its own local object inventory and contains sound beds and foreground events. The latest intake adds historic field recordings, fantasy and cyberpunk ambiences, and noise variants with measured spectra. The coverage ledger shows remaining source slots and the number of provider previews. [Archive overview](SOURCE_ARCHIVE.md) · [Coverage ledger](evidence/source-gap-coverage.json) · [Source manifest](../content/source-manifest.json)

## Store library release (0.2.0, 28 November 2026)

The full source archive ships as 50 on-demand Play packs (owner bulk decision, no per-track listening review; see D20). Of 999 source files, 983 are distributed as stereo 16-bit FLAC (5.34 GB, about 22 hours) and 16 are excluded by the automated checks:

| Family | Shipped | Excluded | Reasons |
|---|---:|---:|---|
| Natural | 172 | 7 | 7 originals of bundled starter audio |
| Everyday/cozy | 109 | 0 | (one loop-seam failure was re-wrapped and ships) |
| Immersive/fantasy | 380 | 0 | |
| Noise/frequency | 84 | 2 | clipping beyond repair (1.6% and 2.0% of samples in flat full-scale runs) |
| ASMR/sensory | 91 | 6 | 3 clipping beyond repair, 2 more than 99% silence, 1 same decoded audio as another file |
| Music | 147 | 1 | 1 starter original (Goldberg Aria) |

The 27 `exactByteAliases` were already folded out of the 999-file list. Free: 100 recordings (15 music) in nine free packs; premium: 883 in 41 packs behind `sonvella_premium_monthly`. Packs run 11.5 to 205 MB. Released counts: 983 store recordings plus 8 bundled. All 147 music tracks are existing published music (132 catalog references and 15 benchmark references), so the original-track target is unchanged; 238 recordings are publisher preview encodings. CC BY credits (50) lead the in-app credits. [Plan](../content/release-plan.json) · [Distribution manifest](../content/distribution-manifest.json) · [Pack covers](PACK_ART_BRIEF.md)

## First production session

Rain Observatory offers six rain recordings. The outdoor, terrace, window, roof, close-gutter and roof-and-gutter loops run for 96, 55, 10, 100, 40 and 56 seconds. The 73-second wind and optional Goldberg Aria play independently. The sheltered perspective also uses the 56-second roof-and-gutter recording as a foreground layer for outdoor or terrace rain. All eight recordings are acquired. The illustrated scene, its two perspectives and a three-stage journey are development candidates. The complete dynamic Living World needs event work and review. Release-approved counts currently stand at zero.

For IDs, filenames and measured audio metadata use [the registry](ASSET_REGISTRY.md). For batch reporting use [audio production](AUDIO_PRODUCTION.md). Next production batches pair contrasting acoustic briefs with paced review. A close-miked soft mechanical/page collection needs recording clearance; the next music profile needs a distinct harmonic/arrangement brief, lossless stems and a listening panel before scaling.
