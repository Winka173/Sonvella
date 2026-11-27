# Audio Quality Benchmark

On 27 November 2026, the intake downloaded 39 source files (920,613,865 bytes) from their publishers. Each source has an archived CC0 grant and a SHA-256 fingerprint. The lab pairs 34 technically checked editions with the corresponding publisher files. The editions preserve the downloaded performances or prepare stereo loops from the source recordings. [Intake evidence](evidence/benchmark-source-intake.json)

| V2 benchmark family | Target | Sourced candidate or implementation |
|---|---:|---|
| Rain | 5 | 6 selectable recordings across outdoor, roof, window and gutter perspectives |
| Natural environments | 5 | 5 candidates including open-field wind, surf, brook, evening birds and outdoor thunderstorm |
| Cozy environments | 5 | 5 candidates including fireplace, apartment tone, house clock, tent rain and soft ventilation |
| Fantasy ambience | 5 | 5 candidates including dungeon, cavern, forest, swamp and steampunk boiler |
| Science-fiction ambience | 5 | 5 separate stereo designs from Joth's science-fiction and horror pack |
| Original piano, lo-fi, medieval, ambient and cinematic music | 15 | 0 Sonvella originals. There are 3 new external references per genre and the existing Open Goldberg Aria piano reference. |
| Complete Living Worlds | 5 | 0. Rain Observatory is a functioning layered scene with pending dynamic event work. |
| Infinite Music demos | 3 | 0 |
| Spatial demos | 3 | 0 |
| **Total** | **51** | **25 environment target slots with candidates, 0 hash-specific subjective approvals** |

The local lab indexes 97 editions. The 26 environment candidates include six rain choices for five slots. Four downloads are marked for source comparison only. Three fireplace recordings lost too much bed level at the shared peak ceiling or showed possible clipping. The cyber-city source is mono at 22.05 kHz. The alternate cavern file is preserved with its author's continuous edition. Measurement-based screening leaves listening quality and content review pending. [Audio Quality Lab](http://127.0.0.1:8782/) · [Depth review](AUDIO_DEPTH_RESEARCH.md) · [Baseline comparison](evidence/RAIN_COMPARISON.md)

```powershell
py -3.14 tools/quality_lab/lab.py serve
uv run --python 3.14 --with playwright python tools/quality_lab/smoke.py
```

If the build folder was cleaned, regenerate the prepared editions from the archived originals before serving the lab.

```powershell
foreach ($file in Get-ChildItem content/import_profiles -Filter '*.json') {
    $profile = Get-Content $file.FullName -Raw | ConvertFrom-Json
    if ($profile.sourceFile -like 'content/sources/benchmark-v2/*' -and !$profile.referenceOnly) {
        uv run tools/audio/import_recording.py $file.FullName
        if ($LASTEXITCODE) { throw "Import failed for $($file.Name)" }
    }
}
```

The intake is ready for owner audition, including loop joins, listening comfort, speech, incidental music and calibration on headphones and mono speakers. The demo work and 15 Sonvella originals are still open. The publisher must approve representative listening quality and exact recording rights before the V2 bulk-production gate can pass.
