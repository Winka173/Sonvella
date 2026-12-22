# Audio engine

The first app backend owns one SoLoud engine, three separately looping PCM assets, individual voice gains and master gain. Its mobile session integration configures playback focus and listens for interruptions and noisy-route events. Playback, persistence and transport UI call the backend through a common interface. Validate actual outputs on each target before promoting these capabilities. [Application backend](../lib/audio_backend.dart) · [Architecture decision](ARCHITECTURE.md)

Interruptions: a temporary loss (call, voice note, recording) pauses the sound, keeps the Android audio focus request and foreground service, and plays again when the focus returns. A permanent loss (another player), unplugged headphones and Pause stay paused. iOS tells the two apart only at the end, with `shouldResume`; without it, or when no end is reported, the sound waits for Play. Play pressed during a call is not an error: the sound waits and starts when the call ends (`AudioHeld`, `AudioFocus`). The sleep timer keeps counting meanwhile. [Tests](../test/interruptions_test.dart)

The candidate assets are 32 kHz stereo PCM16, while the backend requests 48 kHz output. The score and weather repeat on different periods. Each file loops across its complete frame range. This first PCM profile avoids encoder padding and simplifies loop inspection at the cost of a 30.72 MB distribution payload. At 32 kHz, retaining the three full sources as float stereo would occupy about 58.6 MiB before resampling, mixer state, artwork and UI resources. This is a calculated size estimate. Test peak resident memory on representative phones and compare FLAC or streaming against start latency and loop continuity before extending the library.

## Native feasibility

The independent native harness connects three original WAVs to a common second-order low-pass node and renders through Windows WASAPI. It also clocks the same mixing graph offline with one, six, twelve and twenty-four independently positioned and panned voices, resampling the source audio to 48 kHz. It checks for complete non-silent blocks and records measured processing time. This establishes a bounded reference against which to profile the app engine. [Native benchmark](PERFORMANCE_REPORT.md) · [Probe implementation](../tools/audio/native_probe.c)

## Next engine gates

| Gate | Acceptance |
|---|---|
| Lifecycle and transport | Start, rapid pause/resume, interruption and route events produce a single coherent engine state. Failed partial loads clean up and retry. Gain changes ramp cleanly. |
| Audio integrity | Record repeated wraps and fades through the app on real output devices. Validate independent loop positions, sample-clock scheduling, no clicks, channel ordering, smooth fade-out and silence after stop. |
| Mixer safety | Extend master headroom to arbitrary combinations, imported material and DSP. Test a master limiter, filter sweeps, automation, six-layer baseline and capability-limited twenty-four layers. |
| Background and system controls | Verify foreground playback service, Android media session, iOS background mode, focus, headphone disconnection, Bluetooth routing, lock screen controls and audio restoration on devices. |
| Resource limits | Measure startup, memory, callback deadlines, underruns, thermals and energy over a complete nighttime session. Offer an adaptive quality policy based on actual results. |
| Advanced engine | Introduce event scheduling, sample-clock journey transitions, module-level DSP, acoustic environments and generative music under the same playback owner. Benchmark each mode against straightforward stereo. |

The starter world's three registered sources constitute a single development mix. Six-layer free playback, twenty-four-layer premium editing, advanced spatialization, full media controls and overnight reliability remain open commercial requirements.
