# Audio performance report

| Active V2 recording | Source duration delivered | Integrated loudness | True peak | Mono fold-down loss |
|---|---:|---:|---:|---:|
| Rainfall | 96 s | −28.60 LUFS | −10.00 dBTP | 0.55 dB |
| Field wind | 73 s | −35.09 LUFS | −13.00 dBTP | See the registry |
| Goldberg Variations Aria | 299.52 s | −27.04 LUFS | −9.00 dBTP | 1.94 dB |

Rough full-scale peak-sum bound across the three mastered assets is 0.895, approximately −0.97 dBFS, assuming linear unity gain. This is an asset-domain bound. Runtime resampling, DAC output and any future processing require separate checks. The current 48 kHz source profile matches the web engine's requested rate. Three decoded float32 stereo sources would occupy about 171.6 MiB if fully retained in that format. Measure actual desktop and mobile resident usage before scaling. [Registry measurements](../assets/registry/audio.json)

Chrome 158 produced audio about 5.1 seconds after the automated Play command, including harness overhead. During 105 seconds of foreground offline playback, all 210 sampled windows contained signal through the environmental loop periods. Sampling cannot rule out brief glitches. Historical browser and WASAPI timings belong to the earlier source set. Native interruption, continuous capture, battery, background and Bluetooth tests remain pending. [V2 browser evidence](evidence/browser-v2.json) · [Earlier measurements](PERFORMANCE_REPORT.md)
