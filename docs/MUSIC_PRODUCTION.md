# Music production

**Sidereal Hours** is written in D major at 54 BPM, in 4/4. Four sections of eight bars lead to a four-bar return. A quiet bass and close add-nine harmony introduce a rising third and fourth in the lead. The phrase moves over B minor and F-sharp minor, rises into a higher register, thins to long notes, and returns over a suspended dominant. Original FM tines carry the middle register. A soft reed, glass-like wire harp, low plucked bass and slowly beating strings share a short diffuse stereo room.

The MIDI is the performance consumed by the renderer. Timing and velocities vary within small seeded bounds around the composed notes. Articulation and register belong to each instrument. Instrumental parts export separately with `render --stems`. The performance can also open in a standard DAW for arrangement review. Retain alternate takes outside the bundle and choose a release take after listening. [Score](../tools/audio/score.py) · [MIDI](../content/midi/sidereal_hours.mid) · [Instrument definitions](../tools/audio/synthesis.py)

## Collection profiles

These briefs support the full proposed music library. Each new composition requires its own formal and melodic identity. Controlled variation within a track can follow a fixed seed. Introduce a new instrument source only after its exact output and embedding rights are documented.

| Profile | Musical direction | Acceptance focus |
|---|---|---|
| Ambient | Extended voicings with common tones, spacious 45–70 BPM, pads and short answering lines | Subtle development survives low-volume listening |
| Lo-fi and Chillhop | Warm tines, brushed swing, syncopated bass, 65–90 BPM, through-composed turnaround | Coherent groove and variation, frequency balance under quiet playback |
| Soft Piano | Voiced melody, supporting inner voices, pedal-aware envelope, flexible 45–80 BPM | Articulation and mechanics sound plausible |
| Cinematic Ambient | Slow textural arc, low strings, gradual harmonic lift, modest register expansion | Dynamic development without sudden peaks |
| Medieval and Celtic | Modal original phrases, flute and plucked strings, gentle frame drum | Idiomatic instrumental ranges and independent material |
| Fantasy RPG | Exploration, village and sanctuary briefs with acoustic ostinati and recurring motifs | Identity distinct from published game scores |
| Space Ambient | Slowly evolving partials, sustained pedals, pulse only at section changes | Spacious stereo with robust mono translation |
| Synthwave and Chillwave | Warm pulse bass, relaxed sequential arpeggios, restrained drum entrances | Groove stays soft and sectional density changes |
| Zen and Meditation | Breathy lead or bell gestures, long release and rests, sparse inner movement | Silence remains intentional, decays remain clean |
| Acoustic and Jazz | Voice-led extensions, soft upright, guitar or piano, lightly brushed time | Expressive comping with clear phrase endings |
| Dreamscape | Airy register, ambiguous suspended harmony, soft counterlines, evolving stereo | Sustained consonance and a gentle return |

After the primary library, evaluate the experimental genres in master §8.3. Culturally specific genre briefs need contextual and musical review. Future Infinite Music modes also need sample-clock scheduling, phrase grammar, seeded section-level arrangement and state restoration. A fixed MIDI track supplies authored content for the starter world.

## Model and instrument evaluation

The workstation probe reported an RTX 5060 Laptop GPU with **8,151 MiB** total VRAM and **4,847 MiB** free at sampling. The specification describes a different, larger workstation and a MacBook. Model inference memory, speed and output quality have yet to be measured on either. This pass used CPU synthesis.

| Option | Evidence and decision |
|---|---|
| MusicGen / AudioCraft | The publisher lists MIT for code and CC BY-NC 4.0 for weights. Excluded the weights from commercial production. [Meta model card](https://github.com/facebookresearch/audiocraft/blob/main/model_cards/MUSICGEN_MODEL_CARD.md) |
| AudioLDM 2 | The named checkpoint lists CC BY-NC-SA 4.0. Excluded this checkpoint. [University of Surrey model card](https://huggingface.co/cvssp/audioldm2) |
| Stable Audio Open 1.0 | The checkpoint license has a commercial registration condition, revenue threshold and distribution conditions. Account, rights and eligibility review are pending. No weights were loaded. [Checkpoint license](https://huggingface.co/stabilityai/stable-audio-open-1.0/blob/main/LICENSE.md) |
| FluidSynth with externally sourced instrument banks | Evaluate for acoustic work after archiving the bank's instrument/sample rights and its rendered-output terms. The synthesizer's license describes its software. [FluidSynth](https://github.com/FluidSynth/fluidsynth) |
| Hosted music and sound-effect generation | No paid or account-bound service was used. Before any use, record the provider, model, account tier, date and evidence authorizing standalone, subscription-based audio distribution. Reassess Suno, Udio and ElevenLabs only with an identified intended tier and a qualifying agreement. |
| Internal synthesis and MIDI | Selected for this candidate. All synthesis inputs and score events are inspectable. Publisher approval and subjective audition remain distinct gates. [Production evidence](../assets/registry/evidence/original-audio.md) |
