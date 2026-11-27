# Rain Observatory comparison

Feedback on 26 November 2026 described the environment as sounding artificial. The test compares three 20-second excerpts from the same default mix, the same mix with music removed and a trial made from stereo field recordings. All three measured within 0.05 LU of −27 LUFS after level matching. The app bundle and its saved mixes remain intact during the comparison. Listen at [the local comparison page](http://127.0.0.1:8781/) when the preview is open.

| Layer or reference | Share of spectral power below 500 Hz | 2–6 kHz power | True peak after level matching |
|---|---:|---:|---:|
| Sonvella isolated synthesized rain | 1.34% | 59.26% | −17.52 dBTP |
| AderuMoro interior window rain | 68.80% | 8.84% | −4.15 dBTP |
| Signature Sounds window rain | 65.56% | 8.40% | −4.50 dBTP |

The ratio describes these excerpts. The synth favors upper-mid filtered noise and disperses restrained transients. The two references have much more low/mid energy and occasional stronger drops at the same integrated loudness. This supports testing recorded window rain in the scene. The underlying synth's wind layer also uses periodic gust envelopes and two narrow synthesized resonances. Applying the current defaults to the examined 20-second segment yields 82.3% music, 14.1% rain and 3.6% wind by isolated-layer mean-square energy. These are energy fractions, with no claim about subjective loudness fractions or variation outside the measured segment.

Trial C uses the AderuMoro bed, gentle 85 Hz high-pass and 1.3 kHz low-pass on Akacie's forest wind, and filtered wind RMS at 27% of the rain's RMS. Its peak is −4.37 dBTP at the level-matched listening volume. A longer trial needs listening for sharp drops, background voices, repeat cues and mono playback. The raw wind excerpt is negatively correlated between channels, so verify headphone and mono output before choosing an independent long-running stem. Original uncompressed sources and publisher review are still needed before any release lock. The assets here are for a local comparison.

YouTube descriptions offer two experience references. Sleeptight describes rain personally recorded on location without music. Real Rain, No Thunder describes four field recordings at staggered lengths. Measurements use the Freesound clips and project assets. The YouTube references are based on the published descriptions. [Sleeptight](https://www.youtube.com/watch?v=1eUtTW4XTpg) · [Real Rain, No Thunder](https://www.youtube.com/watch?v=x2DUx_HiY94)

## Reproduce

Save the public HQ Ogg previews with these names under `build/qa/field-reference`. The source listings mark all three recordings CC0 1.0. The hash identifies the exact preview copy.

| File | Source and preview | SHA-256 |
|---|---|---|
| `window_aderumoro.hq.ogg` | [AderuMoro](https://freesound.org/people/AderuMoro/sounds/845591/) · [HQ preview](https://cdn.freesound.org/previews/845/845591_1118942-hq.ogg) | `3ee3bdb4f0185e0b8e36b2dc61414f70b2cb256ea0ae08bd6d1b3b864080c128` |
| `window_signature.hq.ogg` | [Signature Sounds](https://freesound.org/people/SignatureSoundsOrg/sounds/869851/) · [HQ preview](https://cdn.freesound.org/previews/869/869851_19205925-hq.ogg) | `bc81370bf7c734004a0c078152e3914c36e538c1cd10c62bdc20d1c9e6d3960d` |
| `wind_akacie.hq.ogg` | [Akacie](https://freesound.org/people/Akacie/sounds/73708/) · [HQ preview](https://cdn.freesound.org/previews/73/73708_29263-hq.ogg) | `651d767685be02ff6032261f0d5986e344a2cbc27baddbc5dee9ef99ad6a8a1a` |

Run `uv run tools/audio/compare_realism.py` and `py -3.14 -m http.server 8781 --bind 127.0.0.1 --directory build/qa/rain-comparison`. Results are recorded in [the measurement JSON](rain-comparison.json).
