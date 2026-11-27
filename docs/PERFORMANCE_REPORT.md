# Performance measurements

## Offline Chrome playback, 26 November 2026

Chrome 158.0.8127.37 on the development workstation produced the first detected Web Audio sample around 1.79 seconds after the automated Play command. This includes harness and accessibility activation overhead for the command. Foreground playback continued offline for 170 seconds across the 37-second rain, 43-second air and 160-second music loop durations. All 340 sampled 2,048-frame windows contained audio, with absolute peak readings from 0.0198 to 0.0880. Sampling can miss brief glitches between windows. Continuous-capture, physical listening, background reliability, thermal and battery measurements are still open. [Browser evidence](evidence/browser.json)

```powershell
uv run --python 3.14 --with playwright python tools/web/browser_qa.py --soak-seconds 170
```

## Native Windows probe, 26 November 2026

The independent miniaudio 0.11.26 graph was built with Zig 0.14.1's C compiler at `-O2` on Windows 11 build 26200, AMD64 Family 25 Model 97. The run decoded actual starter WAVs, assigned separate position, pan, gain and onset fades, resampled at 48 kHz, passed the mix through a second-order 6.2 kHz low-pass and rendered stereo blocks of 256 frames. Each layer count had 100 warm-up iterations followed by 9,000 measured blocks. File loads, cold decode and hardware queueing lie outside the offline processing interval.

| Independent voices | Mean µs/block | p99 µs/block | Max µs/block | Blocks exceeding 5,333 µs |
|---:|---:|---:|---:|---:|
| 1 | 4.007 | 4.8 | 285.4 | 0 |
| 6 | 16.248 | 20.2 | 46.6 | 0 |
| 12 | 29.145 | 34.4 | 71.5 | 0 |
| 24 | 58.566 | 74.8 | 255.6 | 0 |

A separate three-voice run opened the actual default WASAPI output and advanced 107,520 frames at 48 kHz during a quiet 2.2 s smoke test. These results apply to the small native reference graph and this host. Underrun counters, Bluetooth latency, audibility, Flutter/WASM callback timing, battery, thermal state and long-duration reliability require separate measurement. [Raw JSON](evidence/audio-native-probe.json)

```powershell
uv run tools/audio/native_probe.py
uv run tools/audio/native_probe.py --output --report build/qa/audio-native-probe.json
```

The first invocation fetches and verifies the single-header source into a local cache and caches the compiled harness by source digest. The optional output switch requests desktop speaker playback. The default command runs the offline benchmark.

## Device qualification

On low-, mid- and high-tier phones, record hardware, platform build, engine configuration, channels and sample rate, connection type and thermal state. Test cold start to first audio, memory high-water mark, 1/6/12/24 voices, a high-DSP mix, position automation, Infinite Music, animated worlds, background playback and a real overnight run. Measure actual hardware underruns and device CPU, battery and heat. Re-run after lifecycle and power changes. Web also needs a browser gesture start, offline relaunch, tab background/suspension and quota/eviction tests.

## UI flow rebuild, 28 November 2026

Profile APK (`--target-platform android-x64 --dart-define=SONVELLA_FRAME_LOG=true`) on the Android 9 x86_64 emulator `emulator-5554` (1920×1080, Skia through the host GPU because the manifest opts out of Impeller), driven with `adb input` (no physical mouse). `lib/ui/frame_log.dart` prints build and raster percentiles per 240 frames. Local stand-in art, fonts and silent WAVs replaced the git-ignored media for this run.

| Window | Build p50 / p99 | Raster p50 / p99 | Frames over 16.7 ms |
|---|---|---|---|
| Launch, first play (stage at rest) | 0.3 / 4.2 ms | 16.5 / 17.1 ms | 20 of 242 (raster, warm-up) |
| Eight stage open/close cycles, sidebar and bar | 0.3 / 4.6 ms | 1.3–1.4 / 2.5–16.4 ms | 1 of 976 |
| Stage at rest, playing, rain atmosphere animating | 0.2 / 0.7 ms | 1.7 / 2.8 ms | 0 of 490 |

Build work never exceeded 4.6 ms. The only slow window is first-launch raster warm-up on the emulator. Status: emulator-measured. Physical Android/iPhone frame profiles, 120 Hz devices and Impeller remain open.
