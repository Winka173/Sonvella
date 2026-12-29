# Store-hosted content architecture

[Master Prompt 3](../SONVELLA_MASTER_PROMPT_3.md) supersedes the remote-object-store trial. The application ships an offline starter. Optional packs use Play Asset Delivery on Android and Apple-hosted Managed Background Assets on eligible iOS, iPadOS and macOS builds. Web and older Apple OS versions use the bundled or starter library. Windows downloads static files from Cloudflare R2 (below). No backend, credentials or paid runtime service is shipped.

## Catalog and packaging

The audio registry owns logical IDs, provenance, rights, quality status and the exact content hash. `tools/audio/content_release.py` validates registered distribution WAVs and generates both native pack layouts, one base catalog, attribution and size/change reports. The optimizer groups by subcategory and product, uses measured bytes and retains compatible past placement. An explicit plan can specify shared dependencies, store IDs derived from the logical pack ID, and download policy. The distribution profile accepts full-loop stereo PCM16 WAV up to 32 MiB (read into memory) and stereo 16-bit FLAC up to 512 MiB (streamed from the pack file with `LoadMode.disk`; Play exposes pack files by path). `tools/audio/distribute.py` turns the source archive into FLAC with loudness, true-peak and loop-seam checks, and `tools/audio/plan_release.py` writes the registry rows and the reviewed plan in `content/release-plan.json`. [Audio registry](../assets/registry/audio.json) · [Builder](../tools/audio/content_release.py)

Schema 2 contains the catalog version, minimum app version, delivery mode, logical pack IDs, Android and Apple mappings, pack dependencies and product IDs. Each audio row links its logical ID, version, exact byte count, sample rate, frame count, credit and SHA-256 to a pack. Pack IDs and file paths are derived during generation. User projects continue to use logical references. Native pack paths are resolved again for each playback. The parser rejects unknown references, cycles, duplicate IDs or payloads, size discrepancies and incompatible versions. Store signatures provide distribution authenticity, and per-file SHA-256 and WAV validation catch corruption before playback.

The production pack gate accepts audio registered under `content/distribution/` after the existing quality and rights gate. Starter audio, original production sources, masters, comparison material, production evidence and quarantined files stay outside optional store packs. The development fixture intentionally reuses two bundled rain files and is excluded from release builds. Reported raw sizes are conservative inputs. Play Console and App Store Connect measure the actual limits. [Store setup](STORE_CONTENT_SETUP.md)

## Runtime and storage

Flutter's provider exposes local state, byte counts, explicit store metadata checks, requests, reads, removal and platform-specific controls. The pack graph resolves prerequisites before playback and requests only missing packs. Downloads & Storage shows collection granularity, the store transfer size when available, the audio bytes on disk and actual native state. The existing SoLoud transport plays verified data locally. Pack media stays in store-managed storage and is read without a separate persisted copy. Temporary decoded or encoded data may be held in memory during playback.

Play Asset Delivery refreshes pack locations after process death or application updates. Android changes ship in a new AAB with an increased version code. Apple accepts pack uploads independent of the binary. The opt-in Apple catalog discovers the known `sonvella-catalog` pack through Managed Background Assets. A candidate must extend the current catalog, retain every published audio mapping and refer only to Apple-advertised packs. The app persists the validated result and falls back to its compatible catalog on failure. Publish new audio packs before the catalog pack. Existing IDs and bytes stay intact in additive updates. Hosted qualification is required before enabling independent additions for customers.

The user's settings, mixes, journals and audio data are outside pack storage. Removal goes through platform APIs and protects active playback and packs required by other retained collections. Ordinary backups exclude store media. A richer downloadable inventory, pinning, library search integration and portable project restore are still in progress.

## Windows

The Microsoft Store has no pack service, so `lib/content/windows_packs.dart` fetches the recordings itself: `<sha256>.<mp3|flac>` under one HTTPS folder, three at a time, one collection after the other. Each file is written to a `.part`, continues with a `Range` request, and gets its final name only after its size and SHA-256 match the catalog. A collection counts as downloaded when its `ready` marker names exactly the catalog's files. An unfinished one goes on at the next start. Files live in `%LOCALAPPDATA%\Sonvella\packs`, which Windows keeps inside the package and deletes on uninstall.

`windows/content/catalog.json` is made by `tools/audio/windows_packs.py catalog` from the Android catalog and the manifest of the uploaded files, so the app lists only what can be downloaded; `verify --full` downloads every file again and checks it. The address is in `windows/content/source.txt`, which is not in git because this repository is public: a build without it has the bundled sounds only, and `tools/project/build.py windows` refuses to make one.

A recording is an MP3 where the difference stays under the masking threshold, also across the loop join, and has the original's exact length in SoLoud; otherwise it is the original FLAC (678 MP3, 317 FLAC, 3.35 GB). SoLoud cannot trim an encoder tail shorter than 529 samples, which made 18 of the MP3s up to 44 samples too long; those are FLAC.

Purchases go through `windows/runner/store_bridge.cpp`: the add-ons 9P39V650JKJF (monthly) and 9NGV390G31HH (yearly), found by Store ID, bought with `RequestPurchaseAsync`, and read back from the app licence with its expiry date. Windows keeps that licence, so a subscriber plays offline until the paid period ends.

## Entitlements

An optional pack may require a native subscription product. The same gate runs before requesting that pack and before reading or resuming its audio. Apple checks StoreKit verified, unrevoked auto-renewable transactions and their expiration date. Android queries active Play purchases, verifies the signed payload with the app's public Play verification key and requires acknowledgment. The Android gate requires validated connectivity because the client purchase does not expose a reliably verifiable offline expiry. Audio stays in store storage when a subscription lapses. Both stores have native offer, purchase and restore pathways. Sandbox verification and grace, renewal and revocation testing remain open. Package presence never grants entitlement. A modified client can bypass client-side rules, and decoded audio may be extracted. [Subscription policy](SUBSCRIPTION_ARCHITECTURE.md)

## Capability checkpoint

| Target | Starter | Optional packs | Store evidence |
|---|---|---|---|
| Android | Bundled | PAD request, transfer state, cancel, confirmation, removal and local resolution | Bundletool local download and offline playback verified on API 36. Play-hosted acceptance, updates and store-specific lifecycle pending. |
| iOS/iPadOS 26+ | Bundled | Managed Background Assets bridge and extension inputs | Implemented but unverified, needs Xcode/app group and a device. |
| Older iOS/iPadOS | Bundled | Unsupported | Runtime guard preserves existing minimum OS version. |
| macOS | Bundled | Shared Apple bridge on macOS 26+ in configured App Store build | Project and bridge present. Xcode execution and Mac App Store verification pending. |
| Windows | Bundled | Static files from R2: progress, cancel, resume, SHA-256, removal, offline playback | Download, resume after a kill, looped MP3 and removal run on a PC with the release build; the Microsoft Store purchase needs the published add-ons. |
| Web | Starter and service-worker cache | Unsupported | Browser storage may be evicted. No remote catalog. |

[Requirements and open work](CONTENT_DELIVERY_TRACEABILITY.md) · [Tests](CONTENT_TEST_REPORT.md)
