# Local source archive

The local source archive contains downloaded publisher audio and its provenance. The source manifest records SHA-256, byte count, MIME type, source and license evidence, credit, category and the content-addressed archive path. Review status remains attached to the exact file. [Source manifest](../content/source-manifest.json)

The second intake on 27 November 2026 added 68 distinct files, including 47 full-length Freesound previews and 21 full publisher files. The local archive contains 999 files totaling 7,797,037,640 bytes after the rights review. 0 files have publisher approval. [Technical evidence](evidence/source-archive-qa.json)


| Family | Downloaded source files | Subcategory slots with a source for audition | Master production target |
|---|---:|---:|---:|
| Natural | 179 | 150 | 150 |
| Everyday/cozy | 109 | 100 | 100 |
| Immersive/fantasy | 380 | 100 | 100 |
| Noise/frequency | 86 | 66 | 80 |
| ASMR/sensory | 97 | 70 | 70 |
| Music | 148 references | 0 original works | 100 original works |

All immersive subcategories have sources for audition. The remaining noise and frequency slots are 3 blue-violet, 6 binaural, 5 isochronic. The original music requirement remains open under the download-only directive. [Detailed gap counts](evidence/source-gap-coverage.json)

Medieval recordings include a market, castle corridors, smithies and operating watermills. Fantasy and cyberpunk sources include crystal resonances, forest and waterfall beds, server rooms and fictional city atmospheres. Noise checks measured power slopes and relative band levels. Green-style additions include a steady hair-dryer recording and four water recordings selected for their mid-band emphasis. Mountain Stream 6 measured 14.95 dB above the low band and 8.61 dB above the high band. [The recorded watermill in Prague](https://freesound.org/people/Matthew%20Goodheart/sounds/200320/) · [Dark Factory](https://opengameart.org/content/dark-factory) · [wNoise publisher recordings](https://www.wnoise.org/white-noise-sounds.html) · [Mountain Stream 6](https://bigsoundbank.com/mountain-stream-6-s3219.html)

Two previous noise loops cited ShareAlike originals. A third file’s author stated ShareAlike on the exact track page. Those three files and the newly downloaded layered city ambience with incomplete underlying rights are in quarantine with their exact hashes. [Prior-file evidence](../content/provenance/catalog-intake/freesound/excluded-round2-rights.json) · [Layered audio evidence](../content/provenance/catalog-intake/freesound/excluded-round2-layered-audio.json)

Isochronic research found an explicit noncommercial grant at Iso-Tones and a standalone redistribution restriction at SonoFields. The Inner Space Station’s public-domain notice appeared alongside all-rights-reserved metadata on the linked SoundCloud tracks. The archive retains a measured 6 Hz smooth modulation demonstration as a comparison. [Iso-Tones](https://iso-tones.com/tones/recreational/) · [SonoFields](https://sonofields.sinewavelab.com/products/commercial-license/) · [Inner Space Station](https://www.innerspacestation.org/) · [Linked SoundCloud track](https://soundcloud.com/inner-space-station/natural-isochronic-waves-4-hz) · [Wikimedia demonstration](https://commons.wikimedia.org/wiki/File:Amplitudenmodulation.ogg)

```powershell
py -3.14 tools/audio/source_manifest.py
py -3.14 tools/audio/source_manifest.py --check
py -3.14 tools/audio/source_gaps.py
py -3.14 tools/audio/source_gaps.py --check
```

The gap ledger tracks each master subcategory. It counts sources for audition, identifies provider-encoded previews and leaves the original Sonvella music quotas open. Known alternate versions, duplicate audio and short immersive events have separate entries. [Subcategory coverage](evidence/source-gap-coverage.json)

New files are stored under `content/sources/catalog-intake/`. Their source records and license snapshots are in `content/provenance/catalog-intake/`. The inventory also includes the previous V2 benchmark and the active bundle's source recordings. Identical bytes share an inventory entry. Known comparison editions and short scene effects have their own review roles.

The archive path is `sonvella/source-archive/v1/<family>/<sha256>.<format>`. The integrity value is the local file SHA-256. Source recordings, masters and associated evidence stay on the workstation and in appropriate owner-managed backups.

Source evidence uses exact-file grants from BigSoundBank and author submissions to OpenGameArt, the National Park Service gallery's public-domain declaration, file-specific Wikimedia licensing metadata and SFX Jar's CC0 grants for its own noise files. CC BY 4.0 records preserve the title, creator, source and license for attribution. Public catalog packs need exact-edition publisher approval and credits before store packaging. [NPS Sound Gallery](https://www.nps.gov/subjects/sound/gallery.htm) · [Work With Sounds archive](https://commons.wikimedia.org/wiki/Commons:Work_With_Sounds) · [SFX Jar licensing](https://sfxjar.com/about/)

Freesound sources in the gap intake preserve the provider preview and record the publisher-listed duration alongside its measured duration. Full licensed files from OpenGameArt and the author's Itch.io pack preserve the exact downloaded stream or archive member. The Berklee/OLPC machine recordings include the original attribution parties and the CC BY 3.0 grant in their source records. [Freesound file and preview formats](https://freesound.org/docs/api/overview.html) · [Geouug noise pack](https://geouug.itch.io/noise-loops-sfx-pack) · [Berklee/OLPC recordings](https://opengameart.org/content/13-ambient-machine-sounds)

The master catalog requires curated, distinct items and original Sonvella compositions. Short scene effects, alternate encodes and third-party tracks belong to the source inventory and are reviewed for their intended use. Live distribution needs the approved editions, pack metadata and owner-authorized store releases.
