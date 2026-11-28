# Validation report

## Player widgets, 29 November 2026

Android 15 (API 35) Pixel 7 emulator, release-signed local build of branch player-widgets, 29 November 2026 (a fresh emulator, so no Play build was replaced). Pass: Settings > Widgets > Add player widget pins the small widget through `requestPinAppWidget`; before playback it shows the moon outline, "Nothing playing / Tap to open", and opens the app. After playback: cover, title, detail, pause pill. The pill paused and resumed playback with the app in the background. Swiped from recents and the process killed, a tap on the pill started sound without opening the app (cold engine through `AudioServicePlugin.getFlutterEngine`). The medium widget (added from the launcher picker) started "Field wind" from Quick start, set a 15 min timer (ring around the moon, "Sleeps in 14:57" counting down live in both widgets) and Off cancelled it. A mix saved in the app ("Night roof") became the first quick start and started from the widget while paused. Lock screen: the media notification shows the entry's picture as artwork and "Open-field recording · 14 min left"; pause and resume from it worked. After main decided dark only (D27) the light widget colours were removed; the run above showed the light palette in light system mode and the night palette in dark mode. Fixed during the run: `Space` is not allowed in RemoteViews (the small widget failed to inflate), and launchers ignore `@font` in RemoteViews, so Android titles use the system serif. Not covered: a launcher that hides the pin row, Android 16 keyguard widgets, physical devices. iOS: written, not compiled (K15). Host: `test/player_widgets_test.dart` (11 tests) and the full suite pass, `flutter analyze` clean.

## Full device test of the store library, 28 November 2026

Play closed-test build 0.2.1 (5) installed by Google Play on an Android 15 tablet emulator and BlueStacks Android 9, plus a local release build of `main` through bundletool local testing. Real Play Asset Delivery downloaded, cancelled, resumed after a kill, removed and re-downloaded a free pack, and a FLAC recording streamed from the pack file. The paywall showed the Play price. Six bugs were fixed and re-checked, among them missing media controls on Android 13+ (shrunk icons) and a full disk reported as a network error. The test purchase and the Drive OAuth client fix need the owner. 19 pass, 6 fixed, 5 not run, 1 owner, 1 observation. [Full test](FULL_TEST_2026-11-28.md)

## Second targeted source intake, 27 November 2026

Verified the local SHA-256 and provenance for all 999 archive entries. libsndfile decoded each full file and FFmpeg passed strict decoding on the 68 new selected files. Candidate counts, frequency measurements and same-creator waveform comparisons are recorded alongside the archive hash. The audit retained decoder notices in the source evidence. The development credits check passed for 42 assets. [Coverage ledger](evidence/source-gap-coverage.json) · [Archive QA](evidence/source-archive-qa.json)

## First targeted source intake, 27 November 2026

The local source manifest and subcategory gap ledger passed their check commands. All 934 files matched their SHA-256 values and decoded end to end. FFmpeg strict decoding passed for all 340 MP3s. The earlier mpg123 warning remains recorded for the NPS orca comparison file. Three files with conflicting or incomplete license evidence remain in quarantine. [Coverage ledger](evidence/source-gap-coverage.json) · [Archive QA](evidence/source-archive-qa.json)

## Expanded source archive, 27 November 2026

Verified the SHA-256, byte length, local license evidence and proposed object key for all 681 source entries. libsndfile read every entry end to end, and all 141 MP3 files also decoded with FFmpeg's strict error handling. The audit records decoded aliases and peaks above full scale for review. The manifest rejected a deliberately mismatched SHA-256 in a test. [Source archive evidence](evidence/source-archive-qa.json)

## V2 benchmark intake, 27 November 2026

Verified the downloaded file hashes and archived grants for 39 originals. All 34 prepared editions passed the audio validator. Chrome 158 decoded all 97 lab editions and played five representative prepared editions spanning the new environment groups and music. The browser also exercised A/B switching, hash-specific review export and compact layout. The five audio pipeline regression tests and 42 development asset checks passed. [Intake evidence](evidence/benchmark-source-intake.json) · [Browser evidence](evidence/benchmark-lab-browser.json)

## Flutter platform verification, 27 November 2026

The Web build uses Sonvella's integrity-checked offline cache. Chrome 158 passed 12 checks with no external requests or page errors. The checks include offline reload, all six rain switches, mix compatibility and a one-minute sleep timer that reached silence at 60.71 seconds. Firefox 159 independently selected and played the window edition, then reloaded and resumed audio offline. Playwright WebKit on Windows lacks Web Audio, so Safari playback still requires testing on an Apple device. [Chrome evidence](evidence/browser-platform-web.json) · [Browser engine evidence](evidence/web-engine-matrix.json)

The Android manifest and iOS plist declare their background audio capabilities. Isolated Flutter tests exercise the shared media adapter with a controlled mixer, including initial loading, seek, interruption, pause, restart and stop. An iOS binary needs macOS and Xcode. [Native platform notes](PLATFORM_SUPPORT.md)

Android built and installed a debug APK on an AOSP Android 36 x86-64 emulator. The 311,106,301-byte package includes all eight recordings and SoLoud for `arm64-v8a`, `armeabi-v7a` and `x86_64`. Its SHA-256 is `eb32662d1cc6a3d13271d8399c2b9ecaf27f842a333d0552d8368bbd6d1c6bf7`. With airplane mode on and Wi-Fi off, the window-rain mix produced a 48 kHz AudioFlinger track whose frame count advanced after screen-off. System pause released the track, and system play resumed after waking. The modal now keeps the timer action above Android's navigation bar. The one-minute timer released the track with the screen off after 62.87 seconds. [Android evidence](evidence/android-sleep.json) · [Timer screen](evidence/screenshots/android-sleep-timer.png)

## Selectable rain recordings

The Web development build sealed 58 resources totaling 180,424,565 bytes. Chrome 158 passed 11 checks, including all six rain choices offline with wind muted and piano at zero. All 407 meter samples across the switches stayed above the near-silence threshold and below clipping. Reload resumed the selected recording. A named mix restored the saved recording and perspective, and both legacy and expanded SV1 codes were exercised offline. Edge 158 produced audio for the Vietnamese window-rain selection at 390×844. [Chrome playback evidence](evidence/browser-rain-editions.json) · [Edge evidence](evidence/edge-rain-editions.json) · [Compact Studio](evidence/screenshots/phone-vi-rain-studio.png)

Flutter analysis, five isolated domain tests, five audio pipeline tests, all 42 development assets and 172 EN/VI strings passed their checks. Audio Quality Lab decoded all 25 editions. Flutter doctor reports missing Android SDK and Visual Studio on this host. The release validation still rejects pending publisher asset reviews. Device and complete commercial acceptance remain open.

## Rain Observatory audio depth

Chrome 158 passed nine checks on the AudioWorklet build, including actual playback, offline reload, the Studio perspective control, and Aria seek and restart. The offline manifest contains 54 resources. No external requests or page errors were captured. Audio Quality Lab decoded 17 editions and passed A/B playback, review persistence and export. Flutter analysis, the five audio pipeline tests, and the project check passed with four runtime recordings. [Browser evidence](evidence/browser-depth.json) · [Signal and listening evidence](evidence/depth-listening.json)

During 105 seconds of offline playback, all 210 sampled windows had signal above the near-silence threshold. This crossed each of the three environmental loop lengths. The spaced peak samples quantify sampled continuity. Audible loop joins still require listening review. [Offline soak](evidence/browser-depth-soak.json)

## Music-first UI revision

Chrome passed nine checks covering actual offline playback, album and field-recording discovery, favorite actions, seek and restart, direct player entry in Vietnamese, reduced motion and returning to the mixer. The Aria background changed between sampled frames while playing and remained still after switching Chrome's reduced-motion setting. Visual inspection covered 1320×880 desktop and 390×844 mobile captures. Flutter analysis, the four isolated Dart tests, the five audio pipeline tests and the 37-asset registry check passed. [Browser evidence](evidence/browser-player-rework.json) · [Mobile player](evidence/screenshots/phone-player-aria.png)

## Audio Quality Overhaul V2

- Flutter release-mode Web build succeeded. Its offline bundle contains 52 resources and 130,198,827 bytes. The only bundled WAVs are field rain, field wind and the optional piano performance. Their three SHA-256 digests match the active registry.
- Chrome 158 verified emitted audio, offline reload and playback, byte-range requests, mix-code compatibility, and existing ritual flows. Flutter analysis, four isolated Dart tests, five audio pipeline tests and the asset and dependency checks passed. [Browser evidence](evidence/browser-v2.json)
- Offline playback continued for 105 seconds, crossing both environmental loop durations. All 210 peak windows contained signal. [Measurement details](AUDIO_PERFORMANCE_REPORT.md)
- Audio Quality Lab decoded 13 editions and passed A/B switching, solo audition, review persistence and hash-specific JSON export in a compact viewport. Human ratings and release approval remain pending. [Benchmark](AUDIO_BENCHMARK_REPORT.md)

Evidence date is 26 November 2026, Asia/Bangkok.

| Check | Result |
|---|---|
| Master source integrity and trace | Preserved SHA-256 and 2,487 source records. Reproducible with `py tools/project/trace.py --check`. |
| Asset and credits validation | 36 development entries pass. Commercial gate rejects the pending publishing and quality reviews. |
| Production and pack regression | Five Python tests passed using `py -m unittest discover -s tools/audio -p test_pipeline.py`. |
| Dependency audit | 73 locked package licenses and checked native notices pass `py tools/research/dependency_audit.py --check`. Check exact shipped platform linkages and web binary notices for release. |
| Flutter domain | Four tests pass in an isolated Flutter harness on the unchanged domain files. Covers focus deadline arithmetic, journey ramps, mix code round trip and rejection cases. `tools/project/test_timeline.py` avoids linking audio native hooks. |
| Normal Flutter test entry | Blocked at the SoLoud host build hook by missing Windows C++ build tools. Retest on a provisioned host. |
| Localized copy | Both Vietnamese JSON resources pass identifier/NFC validation. The project checker compared 146 EN/VI key and placeholder pairs. Native editorial review pending. |
| Flutter analysis | `flutter analyze --no-pub` passed with no issues using Flutter 3.50.1. |
| Web build and runtime | The build wrapper produced a 52-resource cache, about 71 MB. Chrome 158 emitted audio from user transport, reloaded offline, served a 16-byte range, changed gains with valid offline import and rejected an invalid code. Favorites, focus history, breathing cues and transient journey gains passed with no captured page errors or external requests. [Browser evidence](evidence/browser.json) |
| Visual inspection | Reviewed the 1320×880 Home, Studio and Journey views and 390×844 English/Vietnamese Home. Evidence is in `docs/evidence/screenshots/`. |
| Offline audio soak | Ran 170 seconds across all three loop durations. None of 340 non-contiguous peak samples fell into the near-silence range. See measurement limitations in the [performance report](PERFORMANCE_REPORT.md). |
| Offline sleep timer | A real one-minute Chrome session changed the player to Resume at 60.31 seconds and the analyser reached silence. The fade curve and locked-screen behavior remain open. [Timer evidence](evidence/browser-sleep.json) |
| Platform launch source | Parsed four changed Android/iOS XML resources, including the source manifest and adaptive icon. Device rendering pending. |
| Windows audio reference | WASAPI device advanced 107,520 frames. See [performance report](PERFORMANCE_REPORT.md) for probe protocol and scope. |
| Physical device | Pending Android/iOS system route, interruption, background, thermal and overnight validation. |
| Asset listening | Pending extended human listening on speakers/headphones, genre review and final artwork/licensing acceptance. |

Web QA uses local Chrome and a loopback static server. The analyser checks actual signal, and the offline reload disables browser network requests. Inspect UI captures as well as the JSON report. Frame pacing, physical loudness and long playback are separate tests.

```powershell
py -3.14 tools/project/check.py
uv run --python 3.14 --with playwright python tools/web/browser_qa.py
```
