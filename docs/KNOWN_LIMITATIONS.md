# Known limitations

| ID | Limit | Impact and next verification |
|---|---|---|
| K01 | Windows host exposes an RTX 5060 Laptop GPU with 8151 MiB VRAM and about 32 GB RAM. | This session did not observe the RTX 5070 Ti/64 GB described in the prompt. Size local models to the measured machine. |
| K02 | The Windows host has Android SDK and an emulator. Xcode and the Visual Studio C++ workload remain unavailable. | Physical Android/iPhone audio routing, background behavior, battery and iOS build still need qualification. Windows host tests that link the native mixer need the C++ toolchain. |
| K03 | Candidate audio and artwork await listening/art and publisher approval. | Development bundles contain real content. The commercial gate rejects pending entries and the approved catalog count stays at zero. |
| K04 | Web offline requires a successful first load from a secure origin or localhost and successful service-worker cache population. | Quota, eviction and Safari remain open. Windows Playwright WebKit lacks Web Audio, so it cannot certify Safari playback. Browser/OS controls can suspend audio and timer execution. |
| K05 | Starter soundscape and journey use three local loops. | 6/12/24 layer qualification, a full dynamic world scheduler, timeline editor, measured spatial rendering and runtime Infinite Music remain open. |
| K06 | Current local persistence covers listening preferences, favorites, saved starter mixes and recent focus activity. | General backup/restore, local import, share codes, storage migration and personal data export are open. |
| K07 | Master V3 has a native store pack implementation. | Play-hosted delivery needs the owner’s non-game listing. Apple signing, Xcode, physical devices and TestFlight are needed for Apple validation. Store lifecycle and Play offline premium policy remain open. [V3 trace](CONTENT_DELIVERY_TRACEABILITY.md) |
| K08 | Externally observable competitor features and reviews were studied. | Hands-on competitor playback, timings, power and present-day complaint prevalence remain unmeasured. |
| K10 | The whole source library (983 recordings) is approved for release by the owner's bulk decision without per-track listening. 238 are publisher preview encodings of longer originals, and all 147 music tracks are existing published music, not Sonvella originals. | Defects surface through listeners; replace previews with full originals when obtained. Original-track and curated-soundscape targets stay open. |
| K11 | Apple packs now hand Dart the pack file path (`path` in `ios/Runner/AppleContentBridge.swift`, shared with macOS, via `AssetPackManager.url(for:)`), so long FLAC streams from the file as on Play. Written on Windows: not yet compiled or played on a Mac or device. | On the Mac: build iOS and macOS, download one free pack through TestFlight or the Background Assets mock server, and play a long FLAC bed and a music track from it. |
| K12 | `validate.py` reports pre-existing art registry gaps (planned scene rows without modification history, delivered scene art without rows, missing launcher foreground PNG). Audio rows pass. | Complete the art rows; until then the 0.2.0 store build uses the documented equivalent flutter command after `content_release.py --verify`. |
| K09 | Vietnamese text passed automated checks. | Native editorial review and device-level assistive-technology coverage are open. |

Use the [release gates](RELEASE_CHECKLIST.md) and [requirement matrix](REQUIREMENT_TRACEABILITY.md) for full remaining scope.

V2 uses six selectable rain recordings, field wind and a complete optional piano track. The benchmark has seven sourced candidates and awaits hash-specific review. Longer recordings increase cache and decode budgets. Physical-device lifecycle, battery, Bluetooth, perceptual quality and production approvals remain pending. [Benchmark](AUDIO_BENCHMARK_REPORT.md) · [V2 performance](AUDIO_PERFORMANCE_REPORT.md)
