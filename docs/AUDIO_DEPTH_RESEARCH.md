# Audio depth review

## External references

| Reference | Observed approach | Decision for Sonvella |
|---|---|---|
| Portal | Multichannel recording is the input to its head-tracked catalogue. Portal also documents a higher-order Ambisonics path for captured outdoor scenes. | Use actual recorded perspectives for the source material. Qualify multichannel or binaural editions from suitable recordings separately. [Capture FAQ](https://portal.app/faq/do-all-portals-support-dynamic-spatial-audio-mac) · [Rendering FAQ](https://portal.app/faq/why-does-the-control-center-indicate-that-spatial-audio-is-not-available-when-im-playing-portal-mac) |
| myNoise | Field-recorded soundscapes offer independent controls and stereo options. | Preserve sources as independent layers and retain a mix without perspective processing for comparison. [Soundscapes](https://mynoise.net/) · [Controls](https://mynoise.net/NoiseMachines/help.php) |
| BetterSleep | It exposes individual layer gains and describes smooth fades in its SmartMix mode. | Keep gain controls familiar. Ramp scene changes without restarting the tracks. [Mixer](https://www.bettersleep.com/support/en/articles/9391523-how-do-i-adjust-the-volume) · [SmartMix](https://www.bettersleep.com/support/en/articles/5412927-what-is-smart-mix) |
| Blanket source | `Sound` handles saved per-source volume. `MainPlayer` uses a GStreamer audio mixer and an output gain. | Keep separate source clocks and one master. Assign a role to each source in the authored scene. [Sound source](https://github.com/rafaelmardojai/blanket/blob/master/blanket/sound.py) · [Main player](https://github.com/rafaelmardojai/blanket/blob/master/blanket/main_player.py) |
| Valve Steam Audio and OpenAL Soft code | Their direct paths model distance, filtering and occlusion. Reflection and reverb paths have separate parameters. | Apply attenuation and spectral cues at the source level. Audition the direct cues before adding a measured room response or HRTF. [Steam Audio guide](https://github.com/ValveSoftware/steam-audio/blob/master/core/doc/guide.rst) · [OpenAL Soft](https://github.com/kcat/openal-soft/blob/master/al/source.cpp) |

These findings are based on first-party documentation and source code. Sonvella uses two SoLoud mixing buses for the distant layers. Each bus has a separate low-pass filter with a fadeable wet control. The bus routes also support the Web build in Sonvella's pinned plugin. [SoLoud filter reference](https://solhsa.com/soloud/biquadfilter.html)

## Existing source audit

The previous default used two field recordings sent straight to stereo at gains 0.77 and 0.28. Rain measured −30.87 LUFS and wind −46.15 LUFS after applying the individual faders, before the master. The approximately 15.3 dB gap makes distant movement faint. The wide, 96-second rain supplies most of the audible field and has 0.764 channel correlation. The 73-second wind has a darker spectrum. Aria retains its original recorded stereo image through a dedicated music path. [Asset registry](../assets/registry/audio.json)

## Rain Observatory perspective

Studio offers two perspectives and remembers the selection. Open air uses the two dry environmental recordings at the existing balances. Under shelter overlays a third, independently looped 56-second roof/gutter recording, slightly to the right. The new close recording has 0.957 correlation and −0.09 dB mono loss, lending it a narrower image. Rain behind it rolls off above the 2.2 kHz low-pass cutoff. The far wind filter is set to 1.05 kHz. Both filters use Q 0.707. Gain and filter changes ramp over approximately 110–180 ms. The rain fader and mute control both rain recordings. A soloed fader or individual track uses its own recording. The processing positions are authored stereo cues. HRTF, room measurements and head tracking remain future work.

Ogrebane publishes the exact 44.1 kHz stereo source as CC0. The author-published MP3 is the available source, which is archived with its hash and captured listing. Delivery is prepared from the existing recording using an overlapping loop and linked gain. [Recording and grant](https://lpc.opengameart.org/content/rain-gutter-loop) · [Import profile](../content/import_profiles/roof_gutter.json)

## Web playback and listening review

Comparing consecutive samples from Chrome with the delivered Aria revealed 128-frame alignment shifts on the single-threaded Web fallback, despite a peak meter showing uninterrupted signal. The cross-origin-isolated preview uses SoLoud's AudioWorklet build. The server sets `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: require-corp`. Use the same headers on a Web host to enable this path. [Local preview server](../tools/web/serve.py)

The A/B editions use two browser recordings with linked gain to match integrated loudness. The measurements include stereo, mono fold-down, spectral balance and live switching. The piano is compared with the delivered WAV independently. Physical-device playback and perceived depth remain pending listening review. [Audio Quality Lab](http://127.0.0.1:8782/) · [Capture measurements](evidence/depth-listening.json)

| Chrome AudioWorklet output | Open air | Under shelter |
|---|---:|---:|
| Raw integrated loudness | −34.17 LUFS | −38.35 LUFS |
| Matched integrated loudness | −38.35 LUFS | −38.35 LUFS |
| Energy from 2 to 6 kHz | 29.48% | 10.42% |
| Mono fold-down loss | 0.60 dB | 0.40 dB |

The live transition kept signal in all 150 consecutive 20 ms windows, with no clipping. The 12-second Aria sample matched the original on both channels to four decimal places after alignment, with equal gain of −10.37 dB per channel. These measurements cover the captured intervals at the default gains.

## Source shortlist

| Role | CC0 candidate | Assessment |
|---|---|---|
| Sheltered rain | AderuMoro, stereo WAV 48 kHz/24-bit, 5:35 | The recorded indoor perspective includes water splashing near the outdoor gutter. First candidate for the full sheltered scene. Original requires a Freesound login. [Source](https://freesound.org/people/AderuMoro/sounds/845592/) |
| Close gutter | DaniloSFX, stereo WAV 48 kHz/24-bit, 0:46 | Close metal gutter detail. The public MP3 preview has 0.374 channel correlation across the tested window, compared with 0.957 for the current loop. Acquire the WAV before authoring a replacement loop. [Source](https://freesound.org/people/DaniloSFX/sounds/672718/) |
| Outdoor rain | Félix Blume, stereo WAV 48 kHz/24-bit, 2:50 | Mid-side recording captures drops on foliage and ground at the forest edge. Original requires a Freesound login. [Source](https://freesound.org/people/felix.blume/sounds/673947/) |
| Outdoor rain | Joseph Sardin, stereo WAV 48 kHz/16-bit, 2:37 | Original WAV downloaded and verified. At equal loudness, the tested 20 seconds peaked at −2.00 dBTP versus −16.89 dBTP for the current rain. Candidate for a more active scene with distinct drops. [Source](https://bigsoundbank.com/summer-rain-on-terrace-s1019.html) |
| Distant wind | Kristoffer Andersson, stereo WAV 48 kHz/24-bit, 2:17 | ORTF recording with tree creaks and birds. Trial as an outdoor texture. Original requires a Freesound login. [Source](https://freesound.org/people/Kristoffer_Andersson/sounds/687309/) |

The [source comparison](http://127.0.0.1:8782/source-comparison/) has two pairs at −30.27 LUFS using 20-second excerpts. It uses the published DaniloSFX MP3 preview and Sardin's original WAV, SHA-256 `66ed2534bdde6c399426e568ce8f82c680d7644d19a7fcd4b73cd3fb3a4a07c8`.

The development app now offers Sardin, AderuMoro and DaniloSFX as selectable recordings, along with alxl's window rain and both earlier rain recordings. The AderuMoro and DaniloSFX editions were prepared from their full-length public previews. The downloaded WAVs underlying those two Freesound listings still need account access. Félix Blume and Kristoffer Andersson remain on the shortlist pending acquisition. [Selectable recordings](CONTENT_CATALOG.md) · [Exact sources](AUDIO_LICENSE_REGISTRY.md)
