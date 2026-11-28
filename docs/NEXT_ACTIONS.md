# Resume Sonvella

Current checkpoints are store-hosted delivery under [Master V3](../SONVELLA_MASTER_PROMPT_3.md) and [Audio Quality Overhaul V2 P0](../SONVELLA_MASTER_PROMPT_2.md). Read [the context index](CONTEXT_INDEX.md) and [implementation status](IMPLEMENTATION_STATUS.md). Follow [TOKEN_OPTIMIZATION.md](../TOKEN_OPTIMIZATION.md).

## Working files and evidence

- Full device test, 28 November 2026: [FULL_TEST_2026-11-28.md](FULL_TEST_2026-11-28.md). Fixed on `main`: Android 13+ media controls (`res/raw/keep.xml`), the full-disk message, result snack bars, pack covers on the shelf, the version label and a silent Drive failure. Done: OAuth SHA-1 corrected and Drive sync passes on the Play build (K13 closed); 0.2.2 (6) uploaded to closed test. License-tester purchase, premium download, cancel and expiry pass. Owner: decide on K14.
- K14 closed (28 November 2026, D25): downloaded recordings play from the Library and the player, keep playing after Downloads closes, join the mixer (up to four strands) and are kept in mixes, favourites, mix codes and Drive sync as catalog ids and levels (listening state version 3). Code: `lib/downloaded_layers.dart`, `lib/content/shelf.dart`, `ListeningSession` layer methods, `WorldAudio.attachDownloadLayer`; tests `test/download_layers_test.dart`.
- Store library 0.2.0 (28 November 2026, branch `content-all`): the whole source archive as 50 on-demand Play packs (983 FLAC recordings, 5.34 GB; 100 free, the rest behind `sonvella_premium_monthly`). Regenerate with `tools/audio/distribute.py`, `plan_release.py` and `content_release.py --plan content/release-plan.json --play-key <file>`. Play-hosted install and subscription testing, the Mac build and Apple device playback test (K11), and art registry gaps (K12) remain open. Pack covers: all 50 drawn by Codex and bundled in 0.2.1 (`content/provenance/pack-covers.md`); publisher art and rights review pending.
- All 50 pack covers are bundled in 0.2.1 (`assets/art/pack_*.webp`, [manifest](../content/provenance/pack-covers.md)). Publisher art and rights review and an in-app crop check on a device remain.
- Scene pictures and effects (28 November 2026, merged from `scenes`): one picture slot per rain recording, wind, ritual and journey stage with a fallback to the two paintings (`lib/scene/art.dart`, planned rows in `assets/registry/scene_art.json`, brief `docs/ART_BRIEF.md` §F for Codex); crossfade and Ken Burns, a live layer per recording, and a moon that wanes with the sleep timer (`docs/UX_REDESIGN.md` §9). Shots: `SHOTS_DIR=build/scenes-shots flutter test test/scenes_test.dart`. Unit and widget tested only; device frame profiling is still open.
- Branch `night-sky` (not merged): the night-sky stage and three mixer variants for the owner to compare in `build/night-sky-shots/index.html` (render with `SHOTS_DIR=build/night-sky-shots flutter test test/night_sky_test.dart`). Run a variant with `--dart-define=SONVELLA_MIXER=scene|dials|lines`. After the choice, keep one, remove `mixerVariant` and merge.

- The migrated Web starter is available at [localhost:8794](http://127.0.0.1:8794/). Six rain recordings share the rain fader, with their own motion, credits and stored selection. See the [test report](CONTENT_TEST_REPORT.md) and [license evidence](AUDIO_LICENSE_REGISTRY.md).
- The Android development APK is in `build/app/outputs/flutter-apk/app-debug.apk`. The Android 36 emulator exercised offline playback, screen-off audio, system media commands and a locked-screen sleep timer. The iOS Simulator build entry requires a Mac and Xcode. [Platform evidence](TEST_REPORT.md)

- Runtime is in `lib/`. The journey, breathing and focus code sits in `lib/rituals/`. Share code encoding is in `lib/mix_code.dart`.
- Actual candidate media is indexed in `assets/registry/`. Sources, generated masters and MIDI are in `content/`. Preserve the original artwork generation prompt and review records on hash-identical runs.
- Rebuild and run with [the README](../README.md). Prior source benchmarks remain historical. See the [V2 performance report](AUDIO_PERFORMANCE_REPORT.md) and [benchmark](AUDIO_BENCHMARK_REPORT.md) for the source-only edition.
- The local [Audio Quality Lab](http://127.0.0.1:8782/) has candidates for all 25 environment slots and 15 new music references. Keep source files and their license snapshots together. [Intake evidence](evidence/benchmark-source-intake.json)
- The local inventory contains 999 source recordings. Measure and audition them before distribution approval. [Source archive](SOURCE_ARCHIVE.md) · [Gap ledger](evidence/source-gap-coverage.json)
- A local AAB exercised two on-demand rain packs, integrity checks, offline playback and dependency-safe removal on API 36. On macOS, verify the Apple downloader target and archives with Xcode and a signed test device. The first hosted release also needs approved content and owner store configuration. [Store setup](STORE_CONTENT_SETUP.md) · [Test report](CONTENT_TEST_REPORT.md)
- The Play listing has [privacy](PRIVACY_POLICY.md) and [terms](TERMS_OF_SERVICE.md) documents in EN/VI. Publish the approved support contact in App support before submitting the listing. [Data safety notes](PRIVACY.md)
- Research is cached in domain docs. The master remains read-only. Recheck the trace with `py -3.14 tools/project/trace.py --check`.

## Next executable work

Review the V2 environment candidates and complete reference tracks in Audio Quality Lab. Audition the joins, check for incidental speech or music and review headphones and mono. Record hash-specific ratings. Continue the eleven benchmark experiences with cleared existing recordings. The 15 music slots require original Sonvella tracks. Bulk production requires V2 approval.

1. Exercise interruption, route loss and lock-screen controls on a physical Android phone. Build and run on iOS using macOS and Xcode, then repeat the same tests on an iPhone and test Safari Web playback. Follow [platform support](PLATFORM_SUPPORT.md).
2. Add an event scheduler with deterministic seeds and audio clock scheduling to Rain Observatory. Author separate low-intensity foreground events, respect cooldowns and reduce density during sleep. Review this increment against §11.1 and test elapsed interruptions.
3. Extend the versioned config to portable saved projects and validate a local backup round trip with invalid and future versions before adding personal audio.
4. Stage the next audio/visual collection only with distinct arrangement and acoustic briefs, review metadata and the incumbent batch held intact.

The [release checklist](RELEASE_CHECKLIST.md) tracks the complete commercial scope. Preserve the passing development preview while advancing platform and content work. The production rights gate stays closed pending actual approval.
