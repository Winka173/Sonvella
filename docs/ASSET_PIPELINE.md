# Asset pipeline

1. Choose preexisting recordings with verified authorship and exact commercial, derivative and offline redistribution terms. Keep the complete source and captured rights evidence outside `assets/`.
2. Prepare a hash-pinned import profile and use `uv run tools/audio/import_recording.py <profile>` to stage a source-derived WAV. Preserve native stereo and the performance length where appropriate.
3. Measure loudness, true peak, silence, spectrum, mono behavior and loop bounds. A successful import with `--commit` publishes a measured development recording and updates its registry row. An interrupted publication can be resumed. Verify hashes before packaging and collect listening decisions separately. [Production and review commands](AUDIO_PRODUCTION.md)
4. Complete the rights record. Generate the credits from the checked registry. The development check also detects missing files, incorrect hashes, invalid paths, unsupported licenses, missing evidence, duplicate exact audio, unregistered assets and platform images. Source localization dictionaries receive structural validation.
5. Produce a deterministic archive. The pack includes sorted audio entries, credits, loop points, sample rates, sizes, individual SHA-256 digests and evidence. Read each entry back and validate its checksum before atomically replacing the output. A fixed ZIP timestamp keeps repeated builds identical.

```powershell
uv run --no-project --python 3.14 tools/audio/validate.py --credits
uv run --no-project --python 3.14 tools/audio/validate.py --release
uv run --no-project --python 3.14 tools/audio/pack.py build/review/rain-observatory.zip --development
```

Omit `--development` for a commercial audio pack. The active recordings await release approval. The V2 three-track review archive has 90,007,656 bytes and SHA-256 `55e67bc24ce2b8992a029a68bb819febaabfb906720ff47aab84a45bee648326`. A change to packaged evidence also changes the archive digest.

The current pipeline covers field-recording intake, evidence, conditioning, DSP analysis, review editions and credits. Resumable remote pack transfer, decoder comparison, pack installation and entitlement-aware offline delivery remain open. A fingerprint supports review across batches. Its numerical threshold is a screening heuristic.
