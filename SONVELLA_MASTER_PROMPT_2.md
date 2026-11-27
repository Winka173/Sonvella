# SONVELLA — AUDIO QUALITY OVERHAUL V2

## Professional Audio Engineering, Realistic Sound Design, Spatial Audio & Music Production

---

# 0. CRITICAL PRODUCT QUALITY ISSUE

The current Sonvella implementation has a serious audio quality problem.

The product owner has listened to the existing audio content and reported that it sounds noticeably artificial, synthetic, unrealistic, and insufficiently immersive.

This is a release-critical issue.

Sonvella is intended to be a premium subscription-based audio experience. Users must be willing to listen to its content for minutes or hours every day.

Beautiful UI, sophisticated animations, extensive features, and a large content library cannot compensate for poor audio quality.

From this point forward, audio quality must receive the highest development priority.

You must investigate the actual root causes, redesign inadequate audio production methods, replace unacceptable assets, improve the audio engine, and establish professional audio quality standards.

Do not simply add reverb, stereo widening, spatial effects, or equalization to low-quality source material and declare the problem solved.

Bad source audio remains bad source audio.

This document supplements the original Sonvella Master Prompt and Token Optimization Protocol.

All previously agreed product requirements remain valid.

Where previous audio production approaches conflict with the quality requirements in this document, this document takes priority.

---

# 1. ROLE & RESPONSIBILITY

Act as a multidisciplinary professional audio production and engineering team:

- Senior Audio Engineer
- Professional Sound Designer
- Field Recording Specialist
- Music Producer
- Composer
- Mixing Engineer
- Mastering Engineer
- Spatial Audio Engineer
- Psychoacoustics Specialist
- DSP Engineer
- Generative Music Engineer
- AI Audio Production Specialist
- Game Audio Designer
- Native Mobile Audio Engineer
- Flutter Audio Architect
- Audio Quality Assurance Engineer

Think beyond conventional application development.

Approach Sonvella as a premium audio product whose primary asset is its sound.

Study professional techniques used in:

- Film sound design
- Game audio
- Environmental audio recording
- Music production
- Ambient music
- Spatial audio
- Virtual acoustic environments
- Generative music
- Professional audio mastering

Use these techniques to improve Sonvella without introducing unnecessary complexity or unsustainable infrastructure costs.

---

# 2. IMMEDIATE ACTION — AUDIT THE EXISTING PROJECT

Before producing additional audio assets, inspect the current implementation.

Read:

- Original Master Prompt
- AGENTS.md
- Token Optimization Protocol
- Current architecture documentation
- Audio production documentation
- Asset registry
- Implementation status
- Existing audio generation scripts
- Existing audio engine
- Existing music generation system
- Existing soundscape configurations

Inspect actual audio files.

Determine how each category of audio was produced.

Identify whether the current pipeline relies excessively on:

- NumPy waveform generation
- Basic oscillators
- Sine waves
- Square waves
- Sawtooth waves
- Filtered white noise
- Simplistic FM synthesis
- Random note generation
- Basic MIDI arrangements
- Low-quality General MIDI instruments
- Low-quality soundfonts
- Short repetitive loops
- Artificial stereo duplication
- Generic reverb
- Excessive compression
- Excessive normalization
- Repetitive sound events

Do not assume these are the actual causes until the implementation has been inspected.

Create an audio inventory containing:

- Asset ID
- Asset category
- Source method
- Generation method
- Duration
- Sample rate
- Bit depth
- Codec
- Channel configuration
- Stereo characteristics
- Loudness
- Dynamic range
- Peak level
- Loop characteristics
- Licensing status
- Known quality problems
- Recommended corrective action

Classify existing assets as:

- KEEP
- REMASTER
- RE-RENDER
- REGENERATE
- REPLACE
- QUARANTINE
- REQUIRES HUMAN REVIEW

Do not delete existing assets before preserving a recoverable copy.

Do not discard high-quality assets unnecessarily.

---

# 3. AUDIO QUALITY FAILURE ANALYSIS

Investigate the following potential problems.

## 3.1 Source quality

Determine whether the original audio lacks:

- Natural acoustic detail
- Realistic timbre
- Organic variation
- Environmental complexity
- Instrument realism
- Spatial information
- Natural dynamics
- Natural transients
- Realistic decay
- Emotional musical expression

## 3.2 Synthetic characteristics

Detect or investigate:

- Artificial tonal resonances
- Unnatural harmonic structures
- Excessively stable frequencies
- Repetitive waveform patterns
- Mechanical rhythmic behavior
- Artificial noise textures
- Unnatural attack and release envelopes
- Obvious synthesized artifacts
- Metallic or harsh timbre

## 3.3 Mixing problems

Investigate:

- Frequency masking
- Excessive low-frequency accumulation
- Harsh high-frequency content
- Poor stereo balance
- Excessive stereo widening
- Phase cancellation
- Excessive compression
- Excessive limiting
- Clipping
- Poor gain staging
- Inconsistent perceived loudness
- Excessive reverb
- Inappropriate acoustic environments

## 3.4 Looping problems

Investigate:

- Audible loop boundaries
- Repetitive events
- Short loop durations
- Abrupt waveform discontinuities
- Repeating bird calls
- Repeating thunder events
- Repeating musical phrases
- Identical timing across repeated events

## 3.5 Runtime playback problems

Determine whether the application itself reduces audio quality through:

- Incorrect resampling
- Poor decoding
- Unnecessary transcoding
- Incorrect stereo handling
- Mono downmixing
- Incorrect gain calculations
- Buffer underruns
- Audio thread instability
- Incorrect sample-rate conversion
- Excessive runtime processing
- Incorrect effect ordering
- Clipping during multi-layer playback

Compare the original source files with the actual application output.

Do not assume that poor audio quality originates exclusively from the source files.

---

# 4. REPLACE THE ONE-SIZE-FITS-ALL AUDIO GENERATION STRATEGY

Different categories of audio require different production methods.

Do not use the same synthesis pipeline for every sound category.

Implement the following production strategy.

## 4.1 Realistic environmental sounds

Prioritize authentic field recordings and high-quality licensed source material for:

- Rain
- Thunder
- Ocean waves
- Rivers
- Waterfalls
- Forests
- Jungles
- Birds
- Animals
- Insects
- Wind
- Fireplaces
- Campfires
- Snow environments
- Cafes
- Libraries
- Trains
- Airplanes
- Vehicles
- Mechanical equipment
- Household ambience
- ASMR

Use AI-generated audio when it provides convincing realism and appropriate redistribution rights.

Use procedural synthesis only as a supporting layer when appropriate.

Do not attempt to create all realistic environmental sounds using filtered noise and basic oscillators.

For example, realistic rain requires more than a continuous noise texture.

It may require:

- Broad rainfall ambience
- Individual water droplets
- Surface-specific impacts
- Water accumulation
- Splashing
- Roof resonance
- Window impacts
- Distant rainfall
- Wind variation
- Environmental reflections
- Randomized intensity
- Spatial variation

Create authentic environmental complexity.

## 4.2 Fantasy and science-fiction sounds

Use a hybrid approach:

- AI-generated sound effects
- Real recordings
- Professional sound design
- Granular synthesis
- Spectral processing
- Layered synthesis
- Sample manipulation
- Convolution processing
- Original textures
- Dynamic event systems

Fantasy and science-fiction environments may contain synthetic elements, but those elements must sound intentionally designed rather than cheaply generated.

## 4.3 Procedural audio

Procedural synthesis remains appropriate for:

- White noise
- Pink noise
- Brown noise
- Other explicitly defined noise spectra
- Binaural beats
- Isochronic tones
- Frequency generators
- Electronic drones
- Certain science-fiction textures
- Ambient synthesizer pads
- Procedural modulation
- Supporting environmental layers

Use proper DSP algorithms.

Do not misrepresent synthesized environmental approximations as authentic recordings.

## 4.4 Music

Prioritize:

- AI-generated original compositions
- AI-assisted MIDI composition
- High-quality sampled instruments
- Professional virtual instruments
- Original synthesis where stylistically appropriate
- Stem-based music production
- Humanized performances
- Professional mixing and mastering

Do not rely on basic waveform synthesis for realistic acoustic instruments.

---

# 5. PROFESSIONAL AUDIO SOURCE ACQUISITION

Research and evaluate legally suitable audio sources.

Potential sources include:

- Original field recordings
- CC0 recordings
- Public-domain recordings with verified recording rights
- Commercially suitable CC BY recordings
- Explicitly licensed professional audio libraries
- Original AI-generated audio
- Internally produced sound effects

Investigate platforms such as Freesound and other reputable audio repositories.

Do not automatically approve assets merely because they are labeled free, royalty-free, or commercially usable.

Sonvella distributes audio as a primary product feature.

Many licenses permit background usage in videos or games but prohibit standalone audio redistribution, competing sound libraries, or audio-focused subscription products.

Verify the specific rights required for Sonvella.

Reject assets with:

- Unclear ownership
- Non-commercial restrictions
- Incompatible redistribution restrictions
- Missing attribution requirements
- Unauthorized copyrighted music
- Unauthorized recognizable voices
- Unverified AI generation rights

Maintain complete provenance.

Do not fabricate license verification.

If a source cannot be legally verified, quarantine it and continue with alternatives.

---

# 6. AI AUDIO GENERATION — EXPANDED AUTHORIZATION

You are explicitly authorized to use AI extensively to improve Sonvella's audio quality.

Investigate current commercially suitable audio generation technologies.

Potential research candidates include:

- Stable Audio
- Stable Audio Open
- AudioLDM
- AudioLDM 2
- AudioCraft
- AudioGen
- MusicGen
- Tango
- ElevenLabs Sound Effects
- Suno
- Udio
- Other current high-quality audio generation models

These are research candidates, not automatically approved production tools.

Evaluate each candidate according to:

- Audio realism
- Music quality
- Stereo quality
- Generation duration
- Looping suitability
- Prompt adherence
- Environmental consistency
- Instrument realism
- Noise and artifacts
- GPU requirements
- VRAM requirements
- Local execution support
- Commercial usage rights
- Model weight licensing
- Output licensing
- Redistribution rights
- Subscription product restrictions
- Long-term production cost

Use the available RTX 5070 Ti workstation and 64 GB RAM where appropriate.

Inspect actual available VRAM and system capabilities before selecting models.

Prefer local batch generation when quality and licensing permit.

Do not optimize generation time at the expense of quality.

Long generation jobs are acceptable.

Do not incur external service charges without authorization.

Do not require paid AI APIs during ordinary application usage.

## 6.1 AI candidate generation

For important assets, generate multiple candidates.

Use controlled variations of:

- Generation prompt
- Seed
- Duration
- Environmental characteristics
- Acoustic perspective
- Instrumentation
- Musical structure
- Intensity
- Recording perspective

Select the best candidates using automated analysis and appropriate listening review.

Do not accept the first generated output automatically.

## 6.2 AI sound design prompts

Create reusable prompt templates that specify:

- Sound source
- Physical environment
- Recording perspective
- Distance
- Material characteristics
- Acoustic properties
- Temporal variation
- Stereo characteristics
- Dynamic behavior
- Unwanted artifacts
- Intended listening purpose

Example:

"Original realistic stereo field-recording-style ambience of gentle rainfall on the windows of a wooden mountain cabin at night. Soft irregular water droplets, distant continuous rainfall, occasional wind movement, subtle interior acoustic reflections, natural dynamic variation, no music, no voices, no artificial electronic tones, no abrupt transitions."

Use category-specific generation profiles rather than generic prompts.

---

# 7. PROFESSIONAL MUSIC PRODUCTION OVERHAUL

Music quality must be substantially improved.

Sonvella's music should sound like intentionally composed and professionally produced music, not a technical demonstration of MIDI generation.

## 7.1 Music production methods

Evaluate and combine:

### A. AI-generated complete compositions

Generate original instrumental tracks using suitable AI music production tools.

Where possible, retain:

- Original project files
- Generation parameters
- Musical structure
- Stems
- Alternative arrangements
- Licensing evidence

### B. AI-assisted composition

Use AI to create:

- Chord progressions
- Melodies
- Countermelodies
- Basslines
- Rhythmic patterns
- Arrangement structures
- Musical motifs
- Instrumentation
- Harmonic development

Render the resulting compositions using high-quality instruments.

### C. Sample-based production

Investigate professional sample-based instrument technologies.

Potential formats and technologies include:

- SFZ
- SF2
- Sample-based synthesizers
- Virtual instruments
- Multi-sampled instrument libraries
- Offline audio rendering engines
- Suitable VST or Audio Unit workflows

Do not assume that any particular instrument library is legally redistributable.

Where possible, render instruments during development rather than distributing raw instrument samples.

### D. Hybrid music production

Combine AI composition, MIDI, sampled instruments, original synthesis, stems, and professional mastering.

Choose the method that produces the best audible result for each genre.

---

# 8. HIGH-QUALITY VIRTUAL INSTRUMENTS

Replace low-quality instrument rendering where necessary.

Investigate high-quality instrument libraries for:

## Keyboard instruments

- Concert grand piano
- Felt piano
- Upright piano
- Soft electric piano
- Rhodes-style electric piano
- Celesta
- Music box
- Organ
- Harpsichord

## String instruments

- Acoustic guitar
- Classical guitar
- Lute
- Harp
- Celtic harp
- Violin
- Viola
- Cello
- Double bass
- Soft orchestral strings
- Pizzicato strings

## Wind instruments

- Wooden flute
- Concert flute
- Recorder
- Clarinet
- Oboe
- Soft brass
- Ethnic wind instruments where culturally appropriate

## Percussion

- Soft drums
- Brushed drums
- Frame drums
- Hand percussion
- Gentle cymbals
- Bells
- Chimes
- Mallet instruments
- Soft electronic percussion

## Electronic instruments

- Analog-style synthesizers
- Ambient pads
- Granular textures
- Evolving drones
- Soft arpeggiators
- Warm bass synthesizers
- Atmospheric sound design instruments

Prefer instruments supporting:

- Multiple velocity layers
- Round-robin samples
- Natural release samples
- Sustain behavior
- Legato transitions
- Expression control
- Articulation changes
- Natural resonance
- Realistic attack and decay

Do not select instrument libraries solely because they are small or easy to integrate.

Audio realism is more important than production convenience.

---

# 9. MUSICAL HUMANIZATION

All acoustic and human-performed musical styles must receive appropriate humanization.

Implement:

- Phrase-aware timing variation
- Velocity variation
- Articulation variation
- Note-length variation
- Dynamic phrasing
- Tempo flexibility
- Rubato where stylistically appropriate
- Sustain pedal behavior
- Expression automation
- Natural accents
- Instrument-specific performance rules
- Breathing and phrasing for wind instruments
- Natural bowing behavior for strings
- Guitar strumming variation
- Realistic percussion timing

Humanization must not be uncontrolled randomization.

Variation should follow musical intent.

Avoid:

- Every note having identical velocity
- Perfectly quantized timing everywhere
- Identical articulation
- Mechanically repeated melodies
- Abrupt note endings
- Unnatural instrument ranges
- Impossible instrumental performances

Create genre-specific humanization profiles.

---

# 10. EXPANDED MUSIC GENRES

Preserve all original music requirements.

Expand the production system to support additional high-quality genres.

## Sleep and relaxation

- Deep ambient
- Soft piano
- Felt piano
- Dreamscape
- Ethereal ambient
- Gentle harp
- Music box
- Original lullabies
- Minimalist ambient
- Slow orchestral textures
- Oceanic ambient
- Soft acoustic music

## Focus and productivity

- Lo-fi hip-hop
- Chillhop
- Jazzhop
- Ambient electronic
- Minimalist piano
- Deep focus ambient
- Downtempo
- Soft instrumental jazz
- Dark academia
- Cozy academia
- Study beats
- Instrumental chillwave

## Fantasy and adventure

- Medieval tavern music
- Celtic instrumental
- Fantasy exploration music
- Magical forest music
- Medieval chamber music
- Peaceful village music
- Original bard-inspired music
- Dungeon synth
- Cozy dungeon synth
- Ancient kingdom music
- Fantasy orchestral ambient
- Mythical sanctuary music

## Science fiction and electronic

- Space ambient
- Deep space drones
- Cyberpunk ambient
- Soft synthwave
- Retrowave ambient
- Solarpunk ambient
- Futuristic atmospheric music
- Underwater ambient
- Cosmic soundscapes
- Ambient techno

## Cinematic and emotional

- Neoclassical
- Cinematic ambient
- Emotional piano
- Minimalist orchestral
- Atmospheric post-rock
- Nostalgic instrumental
- Melancholic ambient
- Peaceful cinematic music
- Atmospheric acoustic folk

## Meditation and cultural inspiration

- Zen-inspired instrumental
- Japanese-inspired ambient
- Nordic ambient
- Celtic forest music
- Gentle flute music
- Bell-based meditation
- Soft acoustic meditation
- Nature-integrated instrumental music

Use original compositions.

Do not imitate identifiable artists, copyrighted soundtracks, or protected fictional franchises.

Create culturally respectful genre definitions.

Prioritize meaningful musical diversity rather than superficial variations.

---

# 11. MUSIC COMPOSITION QUALITY REQUIREMENTS

Every composition must have intentional musical structure.

Support:

- Introduction
- Theme establishment
- Motif development
- Harmonic variation
- Countermelody
- Arrangement changes
- Dynamic development
- Breakdown
- Reprise
- Resolution
- Gentle conclusion

Depending on genre, compositions may be minimalistic or complex.

Minimalistic music must still demonstrate intentional development.

Use:

- Music theory
- Harmonic progression
- Voice leading
- Phrase structure
- Tension and resolution
- Modal harmony
- Instrument ranges
- Rhythmic grammar
- Arrangement logic
- Controlled repetition

Avoid:

- Random notes
- Uncontrolled dissonance
- Abrupt key changes
- Unnatural chord transitions
- Endless repetition of one short phrase
- Incoherent instrumentation
- Mechanical timing
- Excessive musical density
- Distracting percussion in sleep content

Do not generate a short four-bar loop and count it as a complete music track.

---

# 12. STEM-BASED MUSIC PRODUCTION

Redesign Infinite Music around a hybrid stem-based architecture wherever this produces better quality than real-time note synthesis.

Create compatible musical stems:

- Piano
- Melody
- Countermelody
- Harmony
- Strings
- Ambient pads
- Bass
- Percussion
- Acoustic instruments
- Electronic textures
- Environmental sounds

Each stem must include relevant metadata:

- Tempo
- Musical key
- Scale
- Mode
- Time signature
- Harmonic progression
- Phrase length
- Bar boundaries
- Entry points
- Exit points
- Compatible stems
- Intensity level
- Arrangement role
- Transition requirements

Do not randomly combine stems solely because they share a genre.

Ensure harmonic and rhythmic compatibility.

## 12.1 Dynamic arrangement engine

Implement an arrangement engine supporting:

- Musical state machines
- Harmonic progression graphs
- Phrase-aware transitions
- Beat-aware transitions
- Bar-aligned transitions
- Dynamic instrumentation
- Stem activation
- Stem deactivation
- Crossfades
- Controlled variation
- Seeded generation
- Long-term arrangement development
- Intensity adaptation

Examples:

During a sleep session:

- Gradually remove percussion.
- Reduce bass intensity.
- Reduce melodic complexity.
- Introduce softer pads.
- Increase quiet intervals.
- Transition toward a gentle environmental soundscape.

During a focus session:

- Maintain consistent musical energy.
- Introduce controlled harmonic variation.
- Avoid distracting abrupt transitions.
- Keep rhythmic patterns stable.
- Change instrumentation gradually.

## 12.2 Hybrid Infinite Music

Where appropriate, combine:

- Pre-rendered high-quality stems
- Procedural arrangement
- Original MIDI generation
- Sample-based instruments
- Real-time synthesis for suitable textures
- Environmental sound layers

The goal is musical quality, not ideological commitment to a particular generation method.

Prefer pre-rendered content when it sounds better and consumes less runtime power.

Do not claim that generated music is literally incapable of repeating.

Describe the system accurately as continuously varying or generative music.

---

# 13. HIGH-QUALITY STEREO AUDIO

True stereo quality is a mandatory foundation.

Do not treat stereo as simply duplicating a mono signal into two channels.

Implement and evaluate:

- Authentic stereo recordings
- Natural stereo imaging
- Stereo balance
- Stereo width
- Mid-side processing
- Phase coherence
- Mono compatibility
- Stereo field preservation
- Independent spatial positioning

Use appropriate stereo processing for each source.

Some localized sounds are naturally suitable as mono point sources.

Some environmental sounds should remain wide stereo or diffuse ambience beds.

Do not artificially widen every sound.

Avoid:

- Excessive stereo separation
- Phase cancellation
- Unnatural left-right movement
- Artificial Haas-effect processing
- Excessively wide bass
- Fatiguing stereo effects

Create a stereo quality validation pipeline.

---

# 14. SPATIAL AUDIO & BINAURAL RENDERING

Implement professional spatial audio where technically feasible.

The primary target is immersive headphone playback using standard stereo headphones.

Do not require users to own specialized Dolby Atmos equipment.

Do not prioritize physical 5.1 or 7.1 surround output over headphone spatial audio.

## 14.1 HRTF

Investigate and implement suitable Head-Related Transfer Function rendering.

Support spatial cues such as:

- Azimuth
- Elevation
- Front and rear positioning
- Interaural time differences
- Interaural level differences
- Direction-dependent spectral filtering

Evaluate suitable HRTF datasets and their licenses.

Investigate SOFA-compatible datasets and tools.

Implement smooth interpolation between source positions.

Avoid abrupt changes when moving audio sources.

Generic HRTFs may not provide equally convincing localization for every listener.

Provide adjustable spatial intensity and an easy stereo fallback.

## 14.2 Spatial source types

Distinguish between:

- Mono point sources
- Stereo sources
- Diffuse ambient beds
- Moving sources
- Near-field sources
- Distant sources
- Environmental reflections

Do not apply identical HRTF processing to every audio layer.

Preserve the natural stereo character of environmental recordings and music where appropriate.

## 14.3 Spatial positioning

Support:

- Left
- Right
- Front
- Rear
- Elevation where supported
- Distance
- Movement
- Position automation
- Environmental interaction

Create an intuitive spatial editor with draggable audio sources.

Provide accessible alternative controls.

## 14.4 Headphone optimization

Implement:

- Natural Stereo mode
- Immersive Binaural mode
- Adjustable spatial intensity
- Headphone-specific listening guidance
- Stereo fallback
- Optional crossfeed where appropriate

Avoid double spatialization when system-level spatial audio is already active, where detection or user configuration is possible.

## 14.5 Advanced spatial technologies

Investigate:

- Ambisonics
- First-order ambisonic recordings
- Higher-order ambisonics where practical
- Binaural ambisonic decoding
- Head tracking
- Device orientation integration
- Multichannel output on supported desktop hardware

These are advanced enhancements.

Do not delay core audio quality improvements to implement them.

Do not market Dolby Atmos support without actual authorized and verified implementation.

---

# 15. PROFESSIONAL ACOUSTIC SIMULATION

Create an acoustic processing system that makes environments sound physically believable.

## 15.1 Convolution reverb

Investigate convolution reverb using appropriately licensed impulse responses.

Support:

- Room impulse responses
- Early reflections
- Reverberation tails
- Wet/dry balance
- Pre-delay
- Frequency-dependent decay
- Acoustic environment transitions

Use efficient partitioned convolution where appropriate.

Do not apply excessive reverb to every sound.

Avoid double reverb on recordings that already contain strong natural reverberation.

## 15.2 Acoustic environment presets

Create approximately 20–30 meaningful acoustic environments.

Examples:

- Small bedroom
- Cozy wooden cabin
- Living room
- Library
- Coffee shop
- Medieval tavern
- Stone chamber
- Castle hall
- Cathedral
- Underground dungeon
- Cave
- Forest
- Open field
- Mountain valley
- Ocean shore
- Train carriage
- Airplane cabin
- Spaceship quarters
- Metallic corridor
- Futuristic laboratory
- Underwater-inspired environment
- Large empty hall
- Ancient temple
- Rainy city alley

Each environment should define:

- Acoustic size
- Reflection behavior
- Absorption characteristics
- Reverb decay
- Early reflection characteristics
- Frequency-dependent damping
- Environmental filtering

Use physically plausible parameters.

## 15.3 Distance simulation

Implement:

- Distance attenuation
- High-frequency attenuation
- Direct-to-reverberant ratio
- Near-field behavior
- Far-field behavior

A distant source should not merely be a quieter copy of a nearby source.

## 15.4 Audio occlusion

Implement optional occlusion effects.

Examples:

- Rain heard through a closed window.
- Wind heard from inside a cabin.
- Crowd ambience heard through a wall.
- Music heard from an adjacent room.
- Thunder heard from a distant valley.
- Machinery heard behind a metallic door.

Use combinations of:

- Low-pass filtering
- Gain attenuation
- Frequency-dependent absorption
- Reflection changes
- Acoustic transitions

Provide smooth interpolation when occlusion changes.

---

# 16. DYNAMIC MULTI-LAYER ENVIRONMENTAL SOUND DESIGN

Redesign Living Worlds using professional game-audio-style sound design.

A Living World should consist of multiple independent audio components rather than one repetitive recording.

## 16.1 Layer categories

Support:

### Base ambience

Long continuous environmental recordings.

### Environmental textures

Supporting sounds such as wind, rain, water, room tone, machinery, or insects.

### Localized point sources

Fireplaces, fountains, individual birds, instruments, mechanical equipment, and similar sources.

### Random events

Occasional environmental events such as:

- Distant thunder
- Door movement
- Wooden floor creaks
- Bird calls
- Water splashes
- Leaves moving
- Train transitions
- Electronic signals

### Music

Optional music integrated naturally into the environment.

### Acoustic processing

Environment-specific reverb, reflections, filtering, and spatial positioning.

## 16.2 Event variation

Each event family should support multiple genuinely distinct recordings or generated variants.

Implement:

- Weighted selection
- Cooldowns
- Minimum intervals
- Maximum intervals
- Randomized timing
- Subtle gain variation
- Appropriate pitch variation
- Spatial variation
- Weather dependencies
- Time-of-day dependencies
- Intensity dependencies
- Event exclusion rules

Avoid excessive pitch shifting that makes realistic sounds unnatural.

Do not repeat the same recognizable event at short predictable intervals.

## 16.3 Example — The Wandering Tavern

Create an environment using:

- Authentic indoor room ambience
- Fireplace recordings
- Rain outside windows
- Distant indistinct crowd ambience
- Original lute music
- Occasional wooden floor sounds
- Door movement
- Ceramic cup sounds
- Distant thunder
- Exterior wind

The fireplace may be a localized source.

Rain should behave as an exterior diffuse source with appropriate filtering.

Music should sound as though it belongs to the acoustic environment.

The room should have coherent reflections.

Occasional events should occur naturally.

The complete result should sound like being inside a believable medieval tavern.

## 16.4 Example — Cozy Rainy Cabin

Use:

- Rainfall bed
- Window droplets
- Roof impacts
- Fireplace
- Exterior wind
- Subtle room tone
- Occasional distant thunder
- Optional soft piano
- Interior acoustic reflections

Support opening and closing the virtual window.

The audio must change naturally through filtering, gain, and acoustic transitions.

## 16.5 Example — Beyond the Stars

Use:

- Deep engine ambience
- Ventilation
- Soft mechanical vibration
- Electronic pulses
- Distant machinery
- Subtle metallic reflections
- Original space ambient music
- Rare environmental events

Avoid turning the environment into an irritating collection of electronic beeps.

---

# 17. SEAMLESS LOOPING OVERHAUL

Improve every looping asset.

Implement appropriate techniques:

- Sample-accurate looping
- Zero-crossing-aware editing
- Crossfade loops
- Equal-power crossfades
- Long environmental recordings
- Multiple loop variants
- Randomized playback offsets
- Independent layer lengths
- Overlapping ambience beds
- Continuous procedural generators

Use different strategies for:

- Environmental recordings
- Musical stems
- Noise generators
- Ambient drones
- Mechanical textures
- Water sounds
- Fire sounds

Do not force every asset to have the same duration.

Prefer sufficiently long recordings when repetition would otherwise be obvious.

Use asynchronous layer timing so that the complete environment does not repeatedly reset into the same arrangement.

Validate loop boundaries through both signal analysis and listening review.

---

# 18. PROFESSIONAL MIXING ENGINE

Upgrade the mixing architecture.

Suggested signal flow:

Source Audio
→ Source Processing
→ Per-Layer Gain
→ Per-Layer EQ and Filtering
→ Spatial Processing
→ Environment Send Effects
→ Category Bus
→ Master Bus
→ Output Protection
→ Audio Device

Adapt this architecture based on actual profiling.

## 18.1 Gain staging

Implement proper internal gain staging.

Prevent clipping when combining multiple layers.

Do not rely on an aggressive master limiter to compensate for incorrect gain calculations.

Use sufficient internal headroom.

Support smooth gain interpolation.

## 18.2 Audio buses

Consider separate buses for:

- Music
- Environmental ambience
- Localized sounds
- Dynamic events
- Noise generators
- Voice guidance
- Spatial processing
- Reverb returns
- Master output

Allow independent category volume where useful.

## 18.3 Equalization

Implement appropriate:

- Parametric EQ
- High-pass filtering
- Low-pass filtering
- Low-shelf filtering
- High-shelf filtering
- Frequency-dependent attenuation
- Gentle tonal shaping

Use EQ to solve actual mixing problems.

Do not apply arbitrary equalization presets to all audio.

## 18.4 Dynamics

Implement appropriate:

- Peak limiting
- True-peak-aware analysis
- Gentle compression
- Dynamic range management
- Transient control where needed
- Smooth automation

Preserve natural dynamics.

Avoid excessive compression and listening fatigue.

## 18.5 Reverb sends

Prefer shared environment reverb buses where appropriate.

This can improve acoustic coherence and reduce CPU usage.

Avoid processing every source through unrelated reverbs that make the environment sound inconsistent.

---

# 19. AUDIO EXPERIENCE MODES

Create a dedicated Audio Experience system accessible from Settings and Now Playing.

## Natural Stereo

- Preserve original sound character.
- Minimal unnecessary processing.
- Natural stereo field.
- Suitable for music and general listening.

## Immersive 3D

- HRTF-based binaural rendering where supported.
- Spatial source positioning.
- Distance simulation.
- Environment-aware acoustics.
- Designed primarily for headphones.

## Cinematic

- Carefully expanded spatial depth.
- Rich environmental layering.
- Controlled dynamics.
- Suitable for fantasy and science-fiction worlds.

## Soft Sleep

- Gentle tonal balance.
- Reduced abrupt events.
- Comfortable dynamics.
- Optional high-frequency softening.
- Smooth transitions.
- Reduced environmental event intensity.

## Deep Focus

- Stable perceived loudness.
- Controlled environmental variation.
- Reduced distracting events.
- Consistent musical energy.

## ASMR Close-Up

- Detailed near-field sound.
- Natural stereo or binaural positioning.
- Controlled transients.
- Comfortable default volume.

## Speaker Optimized

- Speaker-appropriate stereo processing.
- Mono compatibility.
- Reduced headphone-specific processing.
- Device-appropriate tonal balance.

## Original Audio

- Bypass optional creative processing.
- Preserve source character.
- Retain essential output protection.

## Low Power

- Reduced computationally expensive DSP.
- Simplified spatial processing.
- Efficient mixing.
- Preserve acceptable audio quality.

Allow users to switch modes without audible interruptions.

Do not implement these modes as cosmetic labels with identical audio processing.

---

# 20. ADVANCED AUDIO CONTROLS

Expose advanced controls through an optional interface.

Potential controls:

- Master volume
- Music volume
- Environment volume
- Event volume
- Stereo width
- Spatial intensity
- Spatial depth
- Room ambience
- Reverb amount
- Source distance
- Warmth
- Brightness
- Bass
- Treble
- Event density
- Environmental intensity
- Music complexity
- Dynamic range preference
- Headphone mode
- Speaker mode

Keep ordinary playback simple.

Use progressive disclosure for advanced controls.

Do not require technical audio knowledge.

Provide reset actions and meaningful presets.

Implement smooth parameter changes without clicks, pops, or abrupt volume jumps.

---

# 21. AUDIO UI/UX & INTERACTION QUALITY

Preserve the premium Sonvella design direction.

New audio functionality must integrate naturally with the existing product.

Do not turn Sonvella into a complicated professional DAW.

Create two interaction levels:

## Simple experience

For users who only want to listen:

- One-tap playback
- Beautiful artwork
- Simple volume controls
- Sleep timer
- Audio Experience selection
- Optional intensity adjustment

## Advanced experience

For users who want detailed customization:

- Multi-layer mixer
- Spatial editor
- Acoustic environment controls
- Audio effects
- Equalizer
- Dynamic events
- Music stems
- Advanced automation

## 21.1 Spatial editor

Create a visually beautiful spatial audio interface.

Support:

- Dragging sound sources around the listener
- Smooth movement
- Distance indicators
- Animated source activity
- Source selection
- Pinch-to-zoom where appropriate
- Long-press contextual controls
- Undo and redo
- Reset position
- Accessible alternative sliders

The editor should visually communicate sound location and distance.

Do not show fake spatial behavior.

## 21.2 Audio visualization

Implement tasteful audio visualizations where appropriate:

- Real-time spectrum
- Waveform
- Level meters
- Stereo field visualization
- Spatial source activity
- Music stem activity
- Environmental event indicators

Use actual audio data when presenting technical measurements.

Clearly distinguish decorative animations from measured audio visualization.

Avoid distracting visualizations during sleep sessions.

## 21.3 Motion and gestures

Preserve and improve:

- Shared-element transitions
- Mini-player expansion
- Smooth bottom sheets
- Responsive sliders
- Drag-to-reorder audio layers
- Gesture-driven spatial positioning
- Timeline editing
- Haptic feedback
- Micro-interactions
- Smooth preset transitions
- Contextual animation

Target smooth frame pacing.

Audio playback must never stutter because of visual animations.

---

# 22. AUDIO ENGINE TECHNOLOGY RESEARCH

Inspect the current audio architecture before introducing additional dependencies.

Investigate suitable technologies, including:

- Steam Audio
- OpenAL Soft
- Resonance Audio
- libmysofa
- miniaudio
- JUCE
- Oboe
- AAudio
- AVAudioEngine
- Audio Units
- Core Audio
- WASAPI
- Web Audio API
- AudioWorklet
- WebAssembly
- Flutter FFI
- Native C or C++ DSP
- Rust audio libraries
- FluidSynth
- SFZ-compatible rendering tools

These are evaluation candidates, not mandatory dependencies.

For every candidate, evaluate:

- Current maintenance status
- License
- Commercial usage
- Redistribution obligations
- Android support
- iOS support
- Windows support
- Web support
- Flutter integration
- Background playback
- Spatial capabilities
- DSP capabilities
- CPU usage
- Memory usage
- Battery consumption
- Binary size
- Long-term maintainability

Avoid unnecessary engine duplication.

Do not introduce a large framework merely to implement one small effect.

Reuse the existing engine where it is technically sound.

Replace inadequate components incrementally.

Create technical prototypes and compare actual output before selecting major architectural changes.

---

# 23. REAL-TIME AUDIO PERFORMANCE

Professional audio processing must remain stable on mobile devices.

Implement appropriate:

- Real-time-safe processing
- Efficient audio callbacks
- Preallocated buffers
- Efficient decoding
- Lock-free or low-contention communication where appropriate
- Smooth parameter updates
- Efficient resampling
- DSP optimization
- SIMD optimization where beneficial
- Adaptive processing quality
- Shared effect buses

Avoid:

- Blocking file operations on audio threads
- Unnecessary memory allocation on audio threads
- UI-thread-dependent audio scheduling
- Excessive per-layer convolution processing
- Unbounded event scheduling
- Expensive processing for inaudible sources

Prioritize uninterrupted playback.

Use profiling to determine supported layer counts.

Maintain the original target of up to 24 simultaneous layers on capable devices.

Do not force every device to support the maximum configuration.

---

# 24. AUDIO QUALITY STANDARDS

Establish production standards for every category.

## 24.1 Production masters

Prefer:

- WAV or FLAC
- Lossless storage
- 24-bit production masters where appropriate
- 44.1 kHz or 48 kHz sample rates according to source and workflow

Do not upsample low-quality recordings merely to advertise higher specifications.

Preserve original source quality.

## 24.2 Distribution formats

Evaluate:

- AAC
- Opus
- FLAC
- Other platform-compatible formats

Select codecs and bitrates through listening tests and compatibility validation.

Different content categories may require different encoding settings.

Avoid unnecessary transcoding.

## 24.3 Loudness and mastering

Measure:

- Integrated loudness where applicable
- Short-term loudness
- Peak levels
- True peak
- Dynamic range
- Crest factor
- Spectral balance

Establish category-specific loudness targets.

Do not normalize every asset to the same target.

Environmental ambience, music, localized events, and sleep sounds require different mastering strategies.

Maintain sufficient mixing headroom.

## 24.4 Stereo validation

Measure and inspect:

- Channel balance
- Stereo correlation
- Phase coherence
- Mid-side energy
- Mono compatibility

Do not reject natural wide stereo recordings solely because of one numerical metric.

Use measurements to identify problems, not replace listening judgment.

## 24.5 Audio safety

Implement comfortable default levels.

Avoid sudden loud sounds in sleep-oriented content.

Provide smooth fade-in and fade-out.

Do not claim that software volume percentages guarantee safe physical sound-pressure levels.

---

# 25. AUTOMATED AUDIO QUALITY ANALYSIS

Build a reusable audio validation pipeline.

Use suitable tools such as:

- FFmpeg
- FFprobe
- Python
- NumPy
- SciPy
- librosa
- SoundFile
- Suitable loudness analysis libraries
- Spectral analysis tools
- Audio fingerprinting tools

Automatically detect or investigate:

- Corrupted audio
- Missing audio
- Incorrect duration
- Incorrect sample rate
- Unexpected mono conversion
- Unexpected silence
- Clipping
- DC offset
- Excessive peaks
- Frequency anomalies
- Loop discontinuities
- Repetitive patterns
- Duplicate files
- Near-duplicate content
- Unexpected channel imbalance
- Unexpected distortion
- Inconsistent loudness
- Incorrect metadata

Generate:

- Waveform previews
- Spectrograms
- Frequency summaries
- Stereo correlation reports
- Loudness reports
- Loop boundary reports
- Duplicate detection reports
- Quality status reports

Save detailed results to disk.

Return compact summaries to the model.

Do not consume model tokens by repeatedly loading thousands of successful validation results.

---

# 26. SUBJECTIVE LISTENING QUALITY

Automated measurements cannot determine whether music is emotionally engaging or whether an environment sounds believable.

Create a listening review framework.

Evaluate:

- Realism
- Naturalness
- Musicality
- Emotional quality
- Instrument realism
- Environmental coherence
- Spatial depth
- Listening comfort
- Repetition
- Loop quality
- Dynamic behavior
- Long-session suitability
- Audible artifacts

Use a 1–10 rating system where human review is available.

Suggested quality dimensions:

- Source realism
- Musical quality
- Mixing quality
- Spatial quality
- Acoustic quality
- Listening comfort
- Loop quality
- Overall premium quality

Do not fabricate subjective scores.

If the execution environment cannot actually listen to or perceptually evaluate audio, mark subjective quality as requiring human review.

Do not claim that a spectrogram proves a recording sounds natural.

Do not mark audio as professionally approved solely because automated checks passed.

---

# 27. AUDIO BENCHMARK PACK — MANDATORY QUALITY GATE

Temporarily pause bulk production of additional audio assets.

Create a representative Sonvella Audio Quality Benchmark Pack before resuming large-scale content production.

Target:

## Environmental audio

- 5 realistic rain assets
- 5 natural environment assets
- 5 cozy environment assets
- 5 fantasy ambience assets
- 5 science-fiction ambience assets

## Music

- 3 original piano tracks
- 3 original lo-fi tracks
- 3 original medieval tracks
- 3 original ambient tracks
- 3 original cinematic tracks

## Complete experiences

- 5 complete Living Worlds
- 3 Infinite Music demonstrations
- 3 Spatial Audio demonstrations

Total target: 51 benchmark items.

Some complete experiences may reuse the benchmark source assets.

These must represent actual production-quality approaches.

Do not use temporary placeholders as benchmark content.

## 27.1 Comparison versions

For representative assets, produce:

- Original source version
- Processed source version
- Mastered version
- Natural stereo version
- Spatial version where appropriate
- Dynamic multi-layer version where appropriate

For music, compare:

- Existing generation approach
- Improved AI-assisted composition
- Improved instrument rendering
- Improved humanization
- Improved mixing and mastering
- Stem-based arrangement where appropriate

Use loudness-matched comparisons where practical.

Avoid making a version appear better merely by making it louder.

## 27.2 Benchmark playback interface

Create a developer-only Audio Quality Lab.

It should allow:

- Browsing benchmark assets
- Comparing old and new audio
- A/B switching
- Loudness-matched comparisons
- Stereo versus spatial comparison
- Dry versus processed comparison
- Soloing layers
- Inspecting source metadata
- Inspecting quality measurements
- Recording review notes
- Recording human ratings
- Approving assets
- Rejecting assets

Provide an efficient way for the product owner to review actual sound quality.

This interface may be excluded from production builds.

## 27.3 Production approval gate

Do not resume uncontrolled bulk audio generation until:

- The new production pipeline is technically validated.
- Automated audio checks pass.
- Licensing is verified.
- Representative assets are available for listening review.
- The product owner has approved the representative subjective quality.

Continue other independent development tasks while waiting for subjective approval.

Do not allow the entire project to become blocked by this quality gate.

---

# 28. AUDIO ASSET REGISTRY V2

Extend the existing asset registry.

Add fields for:

- Source realism category
- Recording method
- Generation method
- Production profile
- Instrument library
- Instrument licensing
- AI model
- AI model license
- AI output rights
- Generation prompt
- Generation seed
- Source perspective
- Acoustic environment
- Stereo type
- Spatial compatibility
- Loop type
- Loudness measurements
- True peak
- Dynamic range measurements
- Stereo measurements
- Quality analysis results
- Automated validation status
- Human review status
- Human review notes
- Approval status
- Replacement history

Distinguish clearly between:

- Technically valid
- License verified
- Subjectively reviewed
- Approved for production

An asset must not automatically become production-approved merely because it exists and can be played.

---

# 29. AUDIO PRODUCTION AUTOMATION

Build or improve reusable production tools.

Suggested tool categories:

- Source acquisition
- AI audio generation
- AI music generation
- MIDI composition
- Instrument rendering
- Stem rendering
- Humanization
- Audio cleanup
- Audio mastering
- Loop preparation
- Spatial rendering
- Acoustic processing
- Audio quality analysis
- License validation
- Duplicate detection
- Benchmark generation
- Content pack building

Support:

- Batch processing
- Long-running jobs
- Resumable execution
- Checkpoints
- Content hashing
- Intermediate caches
- Deterministic seeds
- Incremental regeneration
- Structured error reporting

Preserve approved assets.

Do not regenerate content unnecessarily.

Use the existing Token Optimization Protocol.

Execution time is not a priority.

Prefer long local computation and batch processing over repetitive model reasoning.

---

# 30. OFFLINE-FIRST ARCHITECTURE

Preserve Sonvella's original constraints:

- No advertisements.
- Subscription monetization.
- No mandatory proprietary backend.
- No mandatory account.
- Offline-first playback.
- No required paid AI APIs during ordinary usage.
- No recurring AI generation costs for user playback.

AI-generated content may be produced during development and distributed through appropriate content packs.

Pre-render expensive processing when it provides better quality or efficiency.

Use real-time processing only where it provides meaningful interactivity or variation.

Examples:

Suitable for offline production:

- Music rendering
- Instrument rendering
- AI audio generation
- Complex sound design
- Mastering
- Static binaural recordings
- Certain expensive acoustic effects

Suitable for runtime:

- Layer mixing
- Gain control
- Dynamic events
- Stem arrangement
- Spatial positioning
- Adjustable filters
- Adaptive intensity
- Sound Journey transitions

Choose the best balance of quality, storage, battery usage, and flexibility.

---

# 31. PLATFORM-SPECIFIC AUDIO BEHAVIOR

Maintain meaningful support for:

- Android
- iOS
- Windows
- Web

Android and iOS remain the primary commercial platforms.

Validate:

- Background audio
- Lock-screen controls
- Bluetooth headphones
- Wired headphones
- Speaker playback
- Audio interruptions
- Device sample rates
- Headphone disconnection
- Audio route changes
- System volume
- Long playback sessions

For Web:

- Respect autoplay restrictions.
- Use suitable Web Audio capabilities.
- Evaluate AudioWorklet for real-time processing.
- Provide appropriate fallbacks.
- Document background playback limitations.

For Windows:

- Support appropriate audio devices.
- Evaluate stereo and multichannel capabilities.
- Maintain efficient long-duration playback.

Do not claim identical audio capabilities across all platforms without verification.

---

# 32. PERFORMANCE AND BATTERY TESTING

Create benchmark scenarios for:

- Single high-quality audio source
- Six simultaneous layers
- Twelve simultaneous layers
- Twenty-four simultaneous layers
- Dynamic Living World
- Spatial audio
- Convolution reverb
- Stem-based Infinite Music
- Music with environmental layers
- Animated visual world
- Background playback
- Overnight playback

Measure:

- CPU usage
- GPU usage
- Memory usage
- Audio underruns
- Audio callback performance
- Frame timing
- Battery consumption
- Thermal behavior
- Startup latency
- Time to first playback

Test quality tiers.

Prioritize audio continuity over visual complexity.

If the device cannot sustain expensive DSP, reduce processing complexity gracefully.

Do not silently degrade audio quality without appropriate design and documentation.

---

# 33. DEVELOPMENT PRIORITIES

Execute this overhaul in the following order.

## P0 — Critical source and playback quality

- Audit current assets.
- Audit actual playback output.
- Identify root causes.
- Quarantine unacceptable assets.
- Improve source acquisition.
- Replace unrealistic environmental audio.
- Improve music composition.
- Improve instrument rendering.
- Implement humanization.
- Improve mixing and mastering.
- Improve stereo quality.
- Improve seamless looping.
- Create the benchmark pack.

## P1 — Immersive audio architecture

- Dynamic multi-layer environments.
- Professional event scheduling.
- Spatial source architecture.
- HRTF-based binaural rendering.
- Distance simulation.
- Audio occlusion.
- Acoustic environment processing.
- Convolution reverb.
- Stem-based Infinite Music.
- Audio Experience modes.
- Advanced audio controls.

## P2 — Advanced enhancements

- Ambisonics.
- Advanced acoustic simulation.
- Head tracking.
- Additional music genres.
- Advanced spatial automation.
- Multichannel desktop output where supported.
- Further audio engine optimization.

Do not prioritize P2 enhancements while source audio still sounds artificial.

---

# 34. DOCUMENTATION & DELIVERABLES

Create or update:

- AUDIO_QUALITY_AUDIT.md
- AUDIO_QUALITY_STANDARD.md
- AUDIO_ENGINE_V2.md
- MUSIC_PRODUCTION_V2.md
- INSTRUMENT_LIBRARY_EVALUATION.md
- AI_AUDIO_MODEL_EVALUATION.md
- SPATIAL_AUDIO_ARCHITECTURE.md
- ACOUSTIC_SIMULATION.md
- INFINITE_MUSIC_V2.md
- AUDIO_BENCHMARK_REPORT.md
- AUDIO_LICENSE_REGISTRY.md
- AUDIO_PERFORMANCE_REPORT.md
- AUDIO_REVIEW_STATUS.md
- IMPLEMENTATION_STATUS.md
- NEXT_ACTIONS.md
- KNOWN_LIMITATIONS.md

Avoid duplicating existing documentation unnecessarily.

Update authoritative documents incrementally.

Provide:

- Actual implementation changes.
- Actual production scripts.
- Actual benchmark audio files.
- Actual benchmark configurations.
- Actual quality analysis reports.
- Actual test results.
- Actual listening review interface.
- Actual licensing evidence where available.

Do not stop after producing documentation.

---

# 35. FINAL ACCEPTANCE CRITERIA

The audio overhaul is successful only when:

- Realistic environmental sounds no longer rely primarily on simplistic synthetic approximations.
- Music demonstrates intentional composition and meaningful musical development.
- Acoustic instruments sound convincing.
- Musical performances contain appropriate expression and humanization.
- Environmental recordings contain natural variation.
- Stereo playback has believable width and depth.
- Multi-layer environments sound coherent.
- Loop boundaries are not distractingly obvious.
- Dynamic events do not repeat predictably.
- Spatial audio provides meaningful positional cues where supported.
- Acoustic environments sound appropriate.
- Mixing does not introduce clipping or excessive compression.
- Audio remains comfortable during extended listening.
- Audio processing does not create unacceptable battery consumption.
- Background playback remains reliable.
- Licensing is verified.
- Benchmark content is available for subjective review.
- Human approval is recorded before bulk production resumes.
- Existing product functionality remains intact.
- UI/UX remains premium, smooth, accessible, and visually coherent.

Do not confuse technical validity with perceptual quality.

Do not confuse a large audio library with a good audio library.

Do not confuse spatial processing with realistic source audio.

Do not confuse procedural note generation with professional music composition.

---

# 36. AUTONOMOUS EXECUTION DIRECTIVE

Begin immediately.

Inspect the existing Sonvella implementation and determine why the current audio sounds artificial.

Do not blindly rebuild the entire application.

Preserve working systems and approved assets.

Replace inadequate audio production methods.

Research and evaluate appropriate AI models, real recordings, sampled instruments, music production tools, spatial audio technologies, and acoustic processing techniques.

Use available AI tools extensively.

Use local GPU computation where practical.

Use reusable scripts and long-running batch jobs.

Execution time is not a concern.

Optimize token consumption without sacrificing quality.

Create the Audio Quality Benchmark Pack.

Implement the developer-only Audio Quality Lab.

Continue improving the audio engine and independent product functionality while subjective review is pending.

Do not resume uncontrolled bulk content production until the benchmark quality gate is satisfied.

Do not merely describe what should be improved.

Implement the improvements.

Sonvella must sound like a premium audio experience, not a collection of computer-generated approximations.

The user should feel that the environment exists around them.

The music should feel intentionally composed and professionally performed.

The sound should remain enjoyable after extended listening.

**SONVELLA — Sound becomes a world.**

**Make the world sound real.**
