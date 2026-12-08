# Implementation status

The 28 November 2026 UI flow rebuild (branch `ui-flow-redesign`) makes the player persistent: the app opens on the stage, collapses to a bar over Library, Rituals and Settings, and mixes with the three strands. Status: coded and host-tested at 390, 840 and 1280 px; Android emulator run recorded in the [performance report](PERFORMANCE_REPORT.md); iOS, macOS and physical devices not yet run. [UX contract](UX_REDESIGN.md) · [Design system](DESIGN_SYSTEM.md) · [Motion policy](MOTION_GUIDELINES.md)

Rain Observatory now offers six locally stored rain recordings with distinct motion. A live selection crossfades inside the rain slot. Named presets, local settings and share codes store the recording and listening perspective. [Content catalog](CONTENT_CATALOG.md) · [License evidence](AUDIO_LICENSE_REGISTRY.md)

Checkpoint for 27 November 2026. Rain Observatory is a runnable development build on Android and Web. iOS has the shared transport and background configuration pending Xcode and device verification. The full release criteria remain in [the matrix](REQUIREMENT_TRACEABILITY.md).

| Workstream | Status | Evidence and remaining work |
|---|---|---|
| Initialization | Tested | Preserved original master hash, 2,487 source records, dated competitor and platform research, shared agent instructions and annotated delivery plan. |
| Reference audio | Tested | WASAPI and a controlled 1/6/12/24-layer native mix probe. It uses reference miniaudio, while the Flutter app uses SoLoud. |
| App transport | Tested on Android emulator, Chrome and Firefox | Offline playback, rain switching, Android AudioFlinger output after screen-off, and system pause/resume. Physical routes, iOS execution and overnight sustained playback are open. |
| Android home-screen widget | Implemented | A resizable 2×1 or 2×2 widget opens the last played mix and pauses it through Android media controls. [Validation](TEST_REPORT.md#android-last-mix-widget-8-december-2026) |
| Audio content | In progress | The app uses seven field recordings and one optional piano performance. The lab has candidates for all 25 V2 environment slots and 15 music references. The local source inventory contains 999 files, with audition sources for all natural, cozy, immersive and ASMR slots. Original music, completed experiences and publisher approvals remain open. [Benchmark](AUDIO_BENCHMARK_REPORT.md) · [Source archive](SOURCE_ARCHIVE.md) |
| Studio and library | Tested on Chrome | Starter mixer, favorites, named mixes, local search and versioned soundscape share code. Offline verification applied a valid code, rejected an invalid one and checked replacement levels. Advanced effects, media import, full filtering and backup are open. |
| Rituals and Journey | Tested on Chrome | Focus and recent history, breathing cues and three-stage journey gain automation exercised offline. One-minute sleep expiry emitted silence at 60.31 seconds. The fade curve, native lifecycle and services, guidance outputs, routine authoring and full editor remain open. |
| Visual and language | In progress | Local EN/VI and custom typography, responsive shell, fullscreen player and capped rain animation. Compact English/Vietnamese and wide Chrome crops reviewed. Full visual modes and physical accessibility audit are open. |
| Tooling | Tested | Generated registries, credits, archive tooling, image conversion and web cache generation. Verified 999 source recordings and generated native store pack inputs on Windows 11. Commercial release gate intentionally fails on pending assets. [Archive evidence](SOURCE_ARCHIVE.md) |
| Billing/content delivery | In progress | PAD bundletool local testing passed pack extraction, SHA-256 and offline playback on Android API 36. Apple bridge and packaging inputs are present. Actual store delivery, native Apple execution and purchases remain unverified. [Architecture](CONTENT_DELIVERY_ARCHITECTURE.md) · [Tests](CONTENT_TEST_REPORT.md) |

See [test results](TEST_REPORT.md), [known limitations](KNOWN_LIMITATIONS.md), [content catalog](CONTENT_CATALOG.md) and [resume checkpoint](NEXT_ACTIONS.md).
