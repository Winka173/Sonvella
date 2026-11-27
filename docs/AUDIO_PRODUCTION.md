# Audio production

Rain Observatory V2 uses preexisting field recordings and a recorded piano performance. The project retains the complete lossless sources and captured rights evidence. Mastering prepares independent environmental joins, removes channel DC and applies a constant loudness adjustment within the true-peak budget. The piano edition preserves the entire performance and uses a 48 kHz delivery copy. [Quality standard](AUDIO_QUALITY_STANDARD.md) · [Source licenses](AUDIO_LICENSE_REGISTRY.md)

```powershell
uv run tools/audio/import_recording.py content/import_profiles/rain_glass.json
uv run tools/audio/produce.py inspect
uv run tools/audio/review.py --report docs/evidence/audio-review-v2.json
py -3.14 tools/audio/validate.py --credits
```

Import defaults to an isolated evaluation output. Pass `--commit` after source evidence review to write the active registry and WAV in a recoverable publication transaction. Retain source bytes, hashes, original labels and category-dependent settings. The legacy synth, score and prior WAVs are historical material. The development CLI disables synthetic rendering while the current source-only directive is active. [Historical audit](AUDIO_QUALITY_AUDIT.md)

Count source recordings, full experiences and technical or subjective approvals explicitly. Imported recordings remain distinct from Sonvella original-content totals. Audio Lab compares registered source/processed editions and collects human review. Keep bulk production paused at the V2 benchmark gate. [Benchmark report](AUDIO_BENCHMARK_REPORT.md)
