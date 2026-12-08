# Validation report

## Android last-mix widget, 8 December 2026

On Windows with Flutter 3.50.1 and Dart 3.14, `flutter test --no-pub test/last_mix_widget_test.dart test/mix_code_test.dart` passed nine tests. The widget tests cover last-played state, pause through the media handler, restoring a played mix over an unplayed edit, legacy listening history, and dispatching cold and warm deep links. Targeted `dart analyze` reported no issues. `flutter build apk --debug --target-platform android-x64` compiled successfully with `GRADLE_USER_HOME=F:\HandyDev\gradle`.

On an Android 15 x86_64 emulator with Pixel Launcher at 1080×2220, the picker placed the 2×1 widget, the empty action opened Library, and playing a named mix updated the widget. Stop changed the Android media session to Paused with the launcher still in front. Play brought Sonvella forward and restored Playing with a fresh activity and with the app already running. Resizing from 2×1 to 2×2 and back preserved the playback state. Local captures `build/widget-qa/playing-2x1-font200.png` and `build/widget-qa/playing-2x2-font200.png` show the full Playing status and Stop control at 200 percent font scale. Longer titles are ellipsized in the compact layout. The emulator exited during the final retained-task rerun. Physical launcher verification remains open.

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
