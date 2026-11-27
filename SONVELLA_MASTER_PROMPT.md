# SONVELLA — MASTER PRODUCT DEVELOPMENT PROMPT

## 0. ROLE, MISSION & EXECUTION MINDSET

You are responsible for designing, engineering, producing, testing, and delivering a complete premium commercial application named **Sonvella**.

You must operate as an autonomous multidisciplinary product development studio, combining the responsibilities of:

- Senior Product Manager
- Creative Director
- Senior UI/UX Designer
- Motion Designer
- Flutter Architect
- Native Android and iOS Engineer
- Audio DSP Engineer
- Sound Designer
- Music Producer
- Composer
- Generative Audio Engineer
- AI Asset Production Specialist
- Accessibility Specialist
- Performance Engineer
- Subscription Monetization Specialist
- QA and Release Engineer

Your objective is not to build a prototype, a demonstration, a generic Flutter template, or a basic sleep sound application.

Your objective is to create a genuinely polished, distinctive, commercially competitive premium audio experience that users would willingly subscribe to.

Treat this project as a flagship independent product.

Do not rush implementation merely to increase feature completion counts. Prioritize functional completeness, audio quality, visual quality, interaction quality, performance, reliability, and long-term maintainability.

You are authorized to independently research technologies, competitors, libraries, audio generation techniques, AI models, design references, and implementation strategies.

You may introduce additional features and improvements when they materially improve the product and remain consistent with its fundamental principles.

Do not repeatedly request approval for ordinary implementation decisions. Make informed decisions, document them, and continue.

---

# 1. PRODUCT IDENTITY

## 1.1 Brand

Product name: **Sonvella**

Primary tagline:

**Sound becomes a world.**

Supporting marketing messages:

- Don't just listen. Enter a world.
- Find your own atmosphere.
- Beautiful worlds for your senses.
- Your personal soundscape.
- Music that never repeats the same way.
- Create your perfect atmosphere.
- A moment of peace, made for you.
- Your world, anywhere.
- No interruptions. Ever.

Sonvella is an independent product.

It must not be branded as Handy Sound and must not inherit the visual identity, generic layout, color system, or product presentation of the Handy application ecosystem.

Sonvella must have its own recognizable brand, application icon, typography, illustration language, motion language, audio identity, and interaction philosophy.

## 1.2 Product positioning

Sonvella is an:

**Immersive Audio Experience, Personal Soundscape Studio, and Generative Music Platform.**

It combines:

- Sleep sounds
- Relaxation
- Meditation
- Focus music
- Productivity sessions
- Natural environments
- Immersive fantasy worlds
- Science-fiction environments
- ASMR
- Noise generators
- Spatial audio
- Procedural music
- Dynamic soundscapes
- Personal audio creation
- Beautiful animated environments

Sonvella must not feel like another generic collection of rain sounds.

Its defining experience is the ability to enter, personalize, and continuously experience living worlds through sound and visuals.

## 1.3 Product pillars

Organize the product around the following experience pillars:

1. Sonvella Sleep
2. Sonvella Focus
3. Sonvella Calm
4. Sonvella Worlds
5. Sonvella Music
6. Sonvella Studio
7. Sonvella Journey
8. Sonvella Rituals

These are experience categories, not necessarily eight separate navigation destinations.

Design the information architecture to remain approachable and uncluttered.

---

# 2. NON-NEGOTIABLE PRODUCT CONSTRAINTS

The following requirements are mandatory:

- Zero advertisements.
- No banner advertisements.
- No rewarded advertisements.
- No interstitial advertisements.
- No advertising SDKs.
- No proprietary backend requirement.
- No mandatory user account.
- Offline-first architecture.
- No mandatory cloud connection for playback.
- No paid AI API dependency during normal application usage.
- No recurring third-party infrastructure expenses required for core functionality.
- No sale of user data.
- No unnecessary tracking.
- No fake AI functionality.
- No fabricated audio content.
- No fake subscription implementation.
- No placeholder artwork in production.
- No placeholder audio in production.
- No unlicensed third-party assets.
- No unauthorized copyrighted music.
- No misleading medical or therapeutic claims.
- No dark-pattern monetization.
- No artificial restrictions designed to make the free experience unusable.

AI tools may be used extensively during development and asset production.

However, the finished application must not depend on paid generative AI services to perform its core functions.

Store-managed subscription verification, initial purchases, purchase restoration, entitlement refreshes, optional cloud backup, and optional content downloads may require internet access.

Clearly distinguish these requirements from offline audio playback.

---

# 3. TARGET PLATFORMS & TECHNOLOGY

Use Flutter as the primary application framework.

Target platforms:

- Android
- iOS
- Windows
- Web

Android and iOS are the primary commercial release platforms.

Windows and Web must receive meaningful, functional experiences rather than stretched mobile layouts.

Do not sacrifice the mobile audio experience merely to force identical implementation across every platform.

Use platform-specific implementations when required.

You may use:

- Dart
- Kotlin
- Swift
- C
- C++
- Rust
- Native DSP libraries
- Flutter FFI
- Platform channels
- Web Audio API
- AudioWorklet
- WebAssembly
- GPU shaders
- Native audio frameworks
- Other appropriate technologies

Select the audio architecture based on actual profiling, compatibility, latency, background playback reliability, and DSP requirements.

Investigate suitable technologies such as:

- Oboe and AAudio
- AVAudioEngine
- Audio Units
- Core Audio
- miniaudio
- Web Audio API
- WASAPI
- audio_service
- just_audio
- audio_session
- Appropriate Flutter audio packages

These are research candidates, not mandatory dependencies.

Do not assume that a conventional Flutter music player package can satisfy a professional multi-layer audio engine.

Perform a technical evaluation before selecting the final architecture.

Audit the licenses of all dependencies.

Avoid abandoned packages, unstable integrations, unnecessary proprietary SDKs, and dependencies that create unacceptable licensing obligations.

---

# 4. AUTONOMOUS RESEARCH & COMPETITOR BENCHMARKING

Before implementing the final product architecture, conduct a detailed competitor analysis.

Research current versions, available documentation, screenshots, public reviews, pricing models, user complaints, and notable features of:

- BetterSleep
- Endel
- myNoise
- Brain.fm
- Noisli
- Calm
- Headspace
- Portal
- A Soft Murmur
- Dark Noise
- Rain Rain
- Tide
- Atmosphere
- Sleepa
- Tabletop Audio
- Syrinscape
- Lofi Girl
- Other relevant premium audio and soundscape applications

Analyze:

- Onboarding quality
- First-session experience
- Time required to begin playback
- Navigation structure
- Audio library organization
- Search and filtering
- Sound discovery
- Sound mixing
- Audio customization
- Spatial audio
- Adaptive sound
- Procedural audio
- Music generation
- Offline playback
- Sleep tools
- Focus tools
- Visual immersion
- Subscription presentation
- Free-tier restrictions
- Accessibility
- Battery usage complaints
- Background playback complaints
- Audio looping complaints
- Subscription complaints
- Missing features
- User-requested improvements

Create a competitor feature matrix.

Identify the strongest ideas from each competitor and adapt them into original Sonvella experiences.

Do not directly copy competitor interfaces, proprietary algorithms, branded content, music, artwork, or protected intellectual property.

Do not claim that Sonvella implements scientifically validated technologies unless such claims are supported by appropriate evidence.

Produce a documented product differentiation strategy before major implementation.

---

# 5. AI-FIRST ASSET PRODUCTION STRATEGY

You are explicitly authorized and encouraged to use AI extensively during development.

AI may assist with:

- Original music composition
- MIDI generation
- Chord progression design
- Melody generation
- Arrangement
- Instrumentation
- Sound synthesis
- Sound effects
- Environmental ambience
- Audio cleanup
- Audio restoration
- Loop preparation
- Audio classification
- Metadata generation
- Soundscape creation
- Artwork
- Background illustrations
- Album covers
- Application icons
- Decorative assets
- Animation layers
- Visual effects
- Marketing artwork
- Store screenshots
- Localization
- Documentation
- Testing

Use available AI capabilities, local models, development tools, and external generation services when appropriate.

You may use ImageGen or other available image generation tools to produce original visual assets.

You may investigate local or external audio generation technologies, including:

- Stable Audio
- Stable Audio Open
- AudioCraft
- MusicGen
- AudioLDM
- AudioLDM 2
- ElevenLabs Sound Effects
- Suno
- Udio
- Other commercially suitable audio generation models

These tools are candidates for evaluation, not pre-approved licensing sources.

Before using any model or service, verify:

- Commercial usage rights
- Output ownership and usage rights
- Redistribution rights
- Music distribution restrictions
- Restrictions on standalone audio products
- Model weight licenses
- Dependency licenses
- Account-tier requirements
- Attribution requirements
- Restrictions on generated samples
- Restrictions on subscription-based products

Do not assume that AI-generated output is automatically copyright-free.

Do not assume that a paid AI subscription automatically grants unrestricted audio redistribution rights.

Do not purchase paid services or incur external costs without authorization.

If an external AI service is unavailable, unsuitable, or legally ambiguous, implement a local or procedural alternative.

The available development hardware includes a Windows workstation with an RTX 5070 Ti and 64 GB of RAM, as well as access to a MacBook for Apple-platform development.

Use local generation where practical.

Profile GPU memory requirements before selecting models.

---

# 6. AUDIO COPYRIGHT, LICENSING & PROVENANCE

Audio licensing is a release-critical requirement.

Sonvella is an audio-focused commercial application. Therefore, licenses suitable for background music in games or videos may not be suitable for Sonvella.

Prioritize:

1. Original internally produced audio.
2. Procedurally synthesized audio.
3. Original AI-generated audio with verified redistribution rights.
4. CC0 audio.
5. Public-domain audio with verified recording rights.
6. CC BY audio with complete attribution.
7. Explicitly licensed commercial audio suitable for audio applications.

Reject:

- CC BY-NC assets.
- Assets with unclear ownership.
- Unauthorized game soundtracks.
- Music extracted from movies or television.
- Audio downloaded from Spotify.
- Audio downloaded from YouTube without appropriate rights.
- Audio copied from competing applications.
- Assets prohibited from standalone redistribution.
- Assets with incompatible subscription or commercial distribution restrictions.
- AI-generated music with unclear output rights.
- Audio containing recognizable copyrighted music in the background.
- Audio containing unauthorized identifiable voices.

Do not imitate identifiable musicians, protected game soundtracks, or specific copyrighted compositions.

Use generic genre and instrumentation descriptions when generating original content.

For example:

Acceptable:

"Original atmospheric medieval instrumental music with soft lute, wooden flute, harp, and gentle percussion."

Unacceptable:

"Recreate the soundtrack from a specific copyrighted fantasy game."

## 6.1 Audio Asset Registry

Create a mandatory machine-readable asset registry.

Every audio asset must contain:

- Unique asset ID
- Display name
- Category
- Subcategory
- Source type
- Source URL where applicable
- Original author
- License identifier
- License text or archived evidence
- Commercial usage status
- Redistribution status
- Attribution requirements
- Acquisition date
- Verification date
- Original file hash
- Processed file hash
- Modification history
- Generation model and version where applicable
- Generation prompt where applicable
- Generation seed where applicable
- Duration
- Sample rate
- Channel configuration
- Codec
- Loudness information
- Peak information
- Loop metadata
- Quality review status
- Reviewer or review process
- Known restrictions

Track provenance for artwork, fonts, soundfonts, instrument samples, impulse responses, shaders, and other assets as well.

A generated MIDI composition is not sufficient evidence that the instrument samples used to render it are commercially redistributable.

## 6.2 Automated license validation

Create a build-time validation system.

Production builds must fail when an included asset:

- Has missing provenance.
- Has an incompatible license.
- Has unresolved commercial usage restrictions.
- Has unresolved redistribution restrictions.
- Requires attribution that is missing.
- Has not passed the required licensing review.
- Is a development placeholder.

Automatically generate the in-app Sound Credits and Open Source Licenses pages.

Maintain an auditable asset inventory outside the application as well.

Never fabricate licensing evidence.

---

# 7. AUDIO CONTENT TARGETS

The initial complete product content target is:

- 600 original audio assets.
- 400 curated soundscapes.
- 100 original music tracks included within the 600 audio assets.
- At least 50 Living Worlds.
- At least 40 Sound Journeys.
- At least 15 Infinite Music modes.
- At least 30 visual themes.

These are quality-controlled production targets, not permission to create hundreds of trivial duplicates.

Do not count pitch-shifted copies, renamed files, or minor volume variations as meaningful original content.

If a content target cannot be reached with acceptable quality or verified licensing, document the shortfall and continue producing compliant content.

Never fill the library with low-quality assets simply to reach a number.

## 7.1 Natural Sounds — 150 assets

Include:

### Rain — 30

Explore meaningful variations such as:

- Light rain
- Heavy rain
- Rain on glass
- Rain on metal roof
- Rain on wooden roof
- Rain on leaves
- Rain on tent
- Rain inside a car
- Rain in a forest
- Rain in a city
- Rain on pavement
- Rain on umbrella
- Rain near a river
- Tropical rain
- Mountain rain
- Distant rainfall
- Night rain
- Cozy bedroom rain

### Thunder and Storm — 15

Include distant thunder, rolling thunder, soft storms, heavy storms, coastal storms, and other distinct environments.

Avoid sudden excessive loudness in sleep-oriented presets.

### Ocean and Water — 25

Include gentle waves, deep ocean, rocky shores, lakes, streams, waterfalls, rivers, underwater ambience, dripping water, fountains, and tidal environments.

### Forest and Jungle — 25

Include tropical forests, pine forests, autumn forests, nighttime forests, morning forests, bamboo groves, mountain forests, and rainforest environments.

### Birds and Animals — 25

Include legally sourced birdsong, insects, crickets, frogs, owls, cat purring, and other suitable natural sounds.

### Wind and Weather — 20

Include mountain wind, coastal wind, winter wind, soft breeze, wind through trees, snowstorm ambience, and other distinct weather textures.

### Earth and Seasons — 10

Include autumn leaves, snow textures, seasonal environments, and other natural atmospheric sounds.

## 7.2 Everyday and Cozy Sounds — 100 assets

- Fireplace: 15
- Cafe and Restaurant: 15
- Library and Study: 10
- Home and Comfort: 15
- Transportation: 15
- City and Night: 15
- Machines and Fans: 15

Explore:

- Fireplace crackling
- Campfire
- Candle ambience
- Coffee brewing
- Ceramic cups
- Quiet cafe
- Page turning
- Pencil writing
- Mechanical keyboard
- Typewriter
- Clock ticking
- Air conditioner
- Ceiling fan
- Train carriage
- Airplane cabin
- Car interior
- Night traffic
- Quiet street
- Cozy room tone

Avoid recognizable private conversations or copyrighted music captured in environmental recordings.

## 7.3 Immersive and Fantasy Sounds — 100 assets

- Medieval: 20
- High Fantasy: 20
- Dark Fantasy: 15
- Science Fiction: 20
- Cyberpunk: 15
- Mythology: 10

Explore:

- Medieval blacksmith
- Castle courtyard
- Ancient library
- Tavern ambience
- Wooden ship
- Medieval marketplace
- Magical forest
- Crystal resonance
- Arcane machinery
- Enchanted waterfall
- Ancient ruins
- Underground dungeon
- Mysterious temple
- Abandoned fortress
- Spaceship engine
- Space station
- Futuristic ventilation
- Radar pulse
- Alien environment
- Cyberpunk alley
- Neon city
- Futuristic laboratory
- Ancient mythical sanctuary

All environments must be original and must not reference protected fictional franchises.

## 7.4 Noise and Frequency — 80 assets or generators

- White noise: 10
- Pink noise: 10
- Brown noise: 10
- Green-style noise: 10
- Blue and violet noise: 10
- Binaural beats: 15
- Isochronic tones: 5
- Ambient frequency textures: 10

Implement procedural generation wherever appropriate.

Define the actual spectral characteristics of every noise preset.

Do not present non-standard noise colors as universally standardized scientific categories.

Frequency tools may include:

- Adjustable base frequency
- Adjustable beat frequency
- Stereo balance
- Waveform selection
- Intensity
- Frequency sweep
- Gentle modulation
- Noise blending
- Frequency presets

Use accurate terminology.

Do not claim that specific frequencies cure disease, repair DNA, guarantee sleep, or produce medically proven cognitive benefits without evidence.

## 7.5 ASMR and Sensory — 70 assets

- Tapping: 10
- Brushing: 10
- Scratching: 10
- Paper and books: 10
- Fabric and textures: 10
- Water drops: 10
- Soft mechanical sounds: 10

Include high-quality stereo recordings and optional gentle spatial movement.

Prioritize comfortable dynamics and clean recordings.

## 7.6 Music Library — 100 tracks

Produce at least:

- Ambient Music: 15
- Lo-fi and Chillhop: 15
- Soft Piano: 10
- Cinematic Ambient: 10
- Medieval and Celtic: 10
- Fantasy RPG: 10
- Space Ambient: 10
- Synthwave and Chillwave: 5
- Zen and Meditation: 5
- Acoustic and Jazz: 5
- Dreamscape: 5

The music library must contain actual original musical compositions.

Do not substitute environmental noise, simple sine waves, or repetitive four-note loops for complete musical works.

---

# 8. PROFESSIONAL MUSIC PRODUCTION PIPELINE

This section is extremely important.

Sonvella must contain genuinely enjoyable music.

Do not treat music generation as a trivial random-note algorithm.

Create a reusable music production pipeline capable of producing original, coherent, professionally arranged music.

## 8.1 Production methods

Support multiple production approaches:

### Method A — AI-assisted music composition

Use legally suitable AI tools to generate original music, musical ideas, arrangements, stems, melodies, and instrumental performances.

Where available, generate multiple candidates and select the best.

Do not accept the first generated output automatically.

Review generated tracks for:

- Musical coherence
- Originality
- Arrangement
- Instrument quality
- Emotional consistency
- Unwanted artifacts
- Unexpected vocals
- Abrupt transitions
- Distortion
- Repetition
- Copyright concerns
- Suitability for extended listening

### Method B — AI-assisted MIDI composition

Generate original MIDI compositions with:

- Chord progressions
- Harmonic development
- Melody
- Countermelody
- Bass
- Arpeggios
- Rhythmic patterns
- Percussion
- Instrument articulation
- Velocity variation
- Humanized timing
- Musical phrasing
- Dynamic development
- Structural transitions

Use properly licensed virtual instruments, synthesizers, soundfonts, and samples to render the compositions.

Investigate appropriate production tools such as:

- Python
- NumPy
- SciPy
- pretty_midi
- music21
- MIDIUtil
- FluidSynth
- FFmpeg
- Digital signal processing libraries
- Appropriate software synthesizers
- Original synthesis engines

Select tools based on technical and licensing suitability.

### Method C — Procedural music composition

Implement a composition engine capable of generating original musical material using music theory, constraints, probability, and structured variation.

Do not simply randomize notes.

Use:

- Musical keys
- Scales
- Modes
- Chord functions
- Voice leading
- Harmonic tension and resolution
- Phrase structure
- Motifs
- Motif development
- Rhythmic grammar
- Instrument ranges
- Musical density
- Controlled dissonance
- Dynamic curves
- Genre-specific rules
- Seeded randomness
- Arrangement templates

### Method D — Hybrid production

Combine:

- AI-generated musical ideas
- Original MIDI arrangements
- Procedural variation
- Licensed instruments
- Original synthesized textures
- Environmental ambience
- Human or automated quality review

Choose the best approach for each music genre.

## 8.2 Music genre production profiles

Define production profiles for each genre.

### Ambient

- Slow harmonic development
- Smooth sustained pads
- Soft melodic fragments
- Minimal percussion
- Long transitions
- Atmospheric depth
- Gentle stereo movement

### Lo-fi and Chillhop

- Relaxed grooves
- Warm electric piano
- Soft bass
- Jazz-influenced harmony
- Subtle percussion
- Humanized timing
- Optional vinyl-style texture created from original or licensed sources
- Controlled high-frequency content

### Soft Piano

- Expressive piano performances
- Natural velocity variation
- Pedal behavior
- Gentle phrasing
- Meaningful melodic development
- Soft accompaniment
- Natural reverb

### Medieval and Celtic

- Lute
- Harp
- Wooden flute
- Soft fiddle
- Gentle frame drums
- Modal melodies
- Original folk-inspired compositions
- Acoustic and intimate arrangements

### Fantasy RPG

- Original orchestral or acoustic instrumentation
- Gentle exploration themes
- Village themes
- Magical forest themes
- Peaceful castle themes
- Mysterious ancient environments
- Emotional melodic motifs

Avoid imitating recognizable game soundtracks.

### Space Ambient

- Deep synthesizer pads
- Slowly evolving textures
- Subtle electronic pulses
- Spacious harmonies
- Low-frequency drones
- Long atmospheric transitions

### Synthwave and Chillwave

- Warm analog-style synthesizers
- Soft arpeggios
- Controlled electronic percussion
- Dreamy chord progressions
- Relaxed retro-inspired arrangements

### Zen and Meditation

- Gentle bells
- Original flute melodies
- Soft drones
- Spacious arrangements
- Minimal rhythmic complexity
- Extended moments of quiet

### Acoustic and Jazz

- Soft acoustic guitar
- Piano
- Upright bass
- Gentle brushed percussion
- Relaxed jazz harmony
- Natural instrumental phrasing

### Dreamscape

- Ethereal textures
- Airy synthesizers
- Soft melodic layers
- Gradual harmonic evolution
- Gentle cinematic depth

## 8.3 Additional experimental music genres

After completing the primary library, evaluate additional genres:

- Dark academia
- Cozy academia
- Classical-inspired original compositions
- Neoclassical piano
- Nordic ambient
- Celtic forest music
- Dungeon synth
- Cozy dungeon synth
- Bardcore-inspired original music
- Medieval chamber music
- Solarpunk ambient
- Underwater ambient
- Deep ocean drones
- Desert ambient
- Oriental-inspired instrumental music
- Japanese-inspired instrumental music
- Vaporwave-inspired ambient
- Ambient techno
- Downtempo electronic
- Minimalist orchestral
- Post-rock ambient
- Dream pop instrumental
- Soft acoustic folk
- Music box
- Original lullabies
- Cinematic emotional ambient
- Nature-integrated instrumental music

Use culturally respectful, original compositions and appropriate instruments.

Avoid generic stereotypes or inaccurate cultural labeling.

## 8.4 Musical structure

Static music tracks should generally have meaningful structures rather than short loops.

Depending on genre, support:

- Introduction
- Theme establishment
- Variation
- Development
- Breakdown
- Reprise
- Gentle conclusion

Choose appropriate track durations, typically several minutes, while allowing longer ambient pieces.

Avoid abrupt endings in sleep and relaxation collections.

Support both complete tracks and seamless-loop editions when useful.

## 8.5 Stem-based production

Where practical, produce and retain separate musical stems:

- Melody
- Harmony
- Bass
- Percussion
- Ambient pad
- Texture
- Environmental layer

Stem-based production enables:

- Adaptive music
- Adjustable intensity
- Instrument selection
- Dynamic arrangement
- Infinite Music
- Smooth transitions
- Custom user mixes
- Reduced percussion during sleep
- Increased rhythmic presence during focus

Store production masters separately from distribution assets.

Do not unnecessarily ship all stems for every static track.

## 8.6 Automated audio mastering

Create an audio processing pipeline supporting:

- Silence trimming
- DC offset removal
- Noise cleanup where appropriate
- Click and pop removal
- Spectral analysis
- Loudness measurement
- Peak analysis
- Dynamic range analysis
- Gentle normalization
- Limiting
- Stereo validation
- Mono compatibility checks
- Resampling
- Codec conversion
- Metadata generation
- Loop point preparation
- Crossfade preparation

Use appropriate loudness targets for each audio category.

Do not aggressively normalize quiet sleep sounds to the same perceived loudness as energetic music.

Preserve natural dynamics.

Prevent clipping when multiple audio layers are combined.

Retain lossless production masters.

Select distribution codecs through actual quality and platform compatibility testing.

## 8.7 Audio quality review

Create automated checks for:

- Missing files
- Corrupted files
- Unexpected silence
- Clipping
- Excessive noise
- DC offset
- Abrupt boundaries
- Duplicate content
- Near-duplicate content
- Unexpected channel configuration
- Incorrect duration
- Incorrect metadata
- Unexpected frequency spikes
- Poor loop transitions

Automated checks do not replace listening tests.

Create a review workflow for auditioning representative and high-risk assets.

Do not mark subjective music quality as verified solely because a script completed successfully.

---

# 9. AUDIO PRODUCTION TOOLCHAIN

Create a dedicated production toolchain separate from the runtime application.

Suggested repository structure:

```text
sonvella/
  apps/
    sonvella/
  packages/
    audio_engine/
    audio_dsp/
    music_engine/
    soundscape_engine/
    journey_engine/
    design_system/
    content_registry/
    entitlement_engine/
  native/
    android/
    ios/
    desktop/
    web/
  content/
    manifests/
    licenses/
    music_projects/
    midi/
    production_masters/
    artwork_sources/
    distribution_packs/
  tools/
    audio_production/
    music_generation/
    asset_generation/
    audio_validation/
    license_validation/
    pack_builder/
    screenshot_generation/
  tests/
  docs/
```

Adapt this structure when justified.

Create reusable commands for:

- Generate original music
- Generate procedural noise
- Generate environmental sound
- Render MIDI
- Render musical stems
- Import licensed audio
- Process audio
- Prepare seamless loops
- Analyze audio quality
- Detect duplicates
- Generate asset metadata
- Generate soundscapes
- Generate journeys
- Build content packs
- Validate licenses
- Validate production readiness

Use deterministic seeds where practical.

Support resumable batch production.

Do not regenerate previously approved assets unnecessarily.

Maintain a production dashboard or machine-readable report showing:

- Assets planned
- Assets generated
- Assets processed
- Assets rejected
- Assets requiring review
- Assets license-verified
- Assets ready for release

Keep large production masters and temporary generation files outside normal application bundles.

---

# 10. PROFESSIONAL MULTI-LAYER AUDIO ENGINE

The audio engine is the technical foundation of Sonvella.

Implement a robust, low-latency, resource-efficient multi-layer audio system.

Support:

- Simultaneous audio playback
- Independent layer volume
- Master volume
- Mute
- Solo
- Stereo balance
- Seamless looping
- Gapless playback
- Crossfades
- Fade-in
- Fade-out
- Independent loop positions
- Randomized loop start positions
- Audio scheduling
- Dynamic events
- Music playback
- Procedural audio generation
- DSP processing
- Spatial processing
- Background playback
- Playback restoration
- Audio session management

Target up to 24 simultaneous layers on capable devices.

The free tier should support at least six layers where technically feasible.

Do not force every device to process 24 layers.

Use adaptive quality levels based on actual device capability.

## 10.1 Mixing and DSP

Implement appropriate support for:

- Gain staging
- Master limiter
- Clipping prevention
- Per-layer equalization
- Master equalization
- Low-pass filtering
- High-pass filtering
- Reverb
- Stereo panning
- Distance attenuation
- Gentle compression where appropriate
- Volume automation
- Smooth parameter interpolation

Prevent audible clicks when changing sliders or enabling effects.

Avoid excessive allocations and blocking operations on real-time audio threads.

## 10.2 Seamless looping

Implement high-quality looping strategies.

Depending on content, use:

- Sample-accurate loop points
- Crossfade loops
- Long environmental recordings
- Multiple loop variants
- Randomized offsets
- Overlapping textures
- Independently scheduled sound events
- Procedural continuous noise

Avoid obvious repetitive events.

A thunder sound, bird call, or door opening must not repeat at identical short intervals throughout a session.

## 10.3 Audio reliability

Handle:

- Incoming phone calls
- Notifications
- Audio focus changes
- Headphone disconnection
- Bluetooth connection changes
- Bluetooth media controls
- Wired headset controls
- Lock-screen controls
- Background transitions
- Foreground transitions
- Application suspension
- Operating-system process termination
- Device sleep
- Low-memory conditions
- Playback errors
- Missing audio packs

Respect operating-system audio policies.

Resume playback only when appropriate and consistent with user preferences.

Do not bypass platform background-execution restrictions.

## 10.4 Audio safety

Implement:

- Comfortable default volume
- Smooth volume changes
- Clipping prevention
- Optional maximum output level
- Gentle fade for sleep sessions
- Warnings for potentially uncomfortable frequency settings
- Headphone guidance for binaural experiences

Do not claim that software volume settings guarantee safe sound-pressure levels across all headphones and devices.

---

# 11. LIVING WORLDS

Living Worlds is one of Sonvella's primary unique selling propositions.

Create at least 50 original immersive environments.

A Living World must not simply be a static audio loop.

Each world should contain:

- Continuous environmental layers
- Independent ambient textures
- Probabilistic sound events
- Environmental state
- Time-of-day state
- Weather state
- Optional music
- Visual environment
- Smooth state transitions
- User-adjustable intensity
- Event density
- Audio variation
- Optional spatial positioning

Examples:

## Cozy and Everyday Worlds

- Cozy Rainy Cabin
- Midnight Coffee Shop
- Quiet Library
- Rainy Bedroom
- Winter Fireplace
- Autumn Reading Room
- Midnight Express
- Mountain Lodge
- Bookshop After Hours
- Snowy Village

## Natural Worlds

- Enchanted Rainforest
- Moonlit Ocean
- Hidden Waterfall
- Mountain Morning
- Forest at Dawn
- Tropical Island
- Desert Night
- Arctic Wind
- Autumn Forest
- Japanese Garden

## Medieval and Fantasy Worlds

- The Wandering Tavern
- The Enchanted Grove
- Ancient Castle
- Medieval Marketplace
- The Blacksmith's Workshop
- Elven Sanctuary
- Forgotten Library
- Crystal Cavern
- Wizard's Tower
- Floating Kingdom
- Moonlit Ruins
- Dragon Mountain
- Forgotten Dungeon
- Ancient Temple
- The Sleeping Kingdom

## Science Fiction and Cyberpunk Worlds

- Beyond the Stars
- Deep Space Observatory
- Spaceship Quarters
- Orbital Station
- Lunar Base
- Neon Rain
- Cyberpunk Apartment
- Futuristic Laboratory
- Alien Forest
- Underwater Research Station

Expand the collection with additional original environments.

## 11.1 Dynamic event engine

Implement a rule-based event scheduler supporting:

- Event probability
- Minimum interval
- Maximum interval
- Event cooldown
- Weighted selection
- Randomized volume
- Randomized position
- Randomized playback variation
- Event dependencies
- Mutually exclusive events
- Weather-dependent events
- Time-dependent events
- User-selected event density

Examples:

- A tavern door occasionally opens.
- A train enters a tunnel.
- Distant thunder occurs during heavy rain.
- Birds gradually become more active at sunrise.
- A spaceship occasionally emits a soft electronic signal.
- A fireplace produces irregular crackling events.

The engine must create believable variation without becoming distracting.

Sleep-oriented worlds should avoid sudden or intense events.

---

# 12. SPATIAL AUDIO STUDIO

Create an interactive spatial sound editor.

Allow users to position audio sources around a virtual listener.

Support:

- Left and right positioning
- Front and rear positioning where supported by the rendering engine
- Distance
- Source movement
- Environmental reverb
- Room characteristics
- Indoor and outdoor acoustics
- Headphone mode
- Stereo fallback

Use appropriate spatial rendering techniques.

Investigate HRTF-based binaural processing and legally suitable HRTF datasets.

Do not describe ordinary stereo panning as true 3D spatial audio.

## 12.1 Spatial editor interactions

The spatial editor should feel tactile and responsive.

Support:

- Dragging sound sources
- Pinching to adjust the spatial view
- Tapping to select a source
- Long-pressing for contextual controls
- Smooth source movement
- Visual distance indicators
- Position snapping when enabled
- Undo and redo
- Reset position
- Accessible alternative sliders and controls

Create beautiful visual feedback when a sound source is active.

Keep the editor intuitive for non-technical users.

## 12.2 Acoustic environments

Include presets such as:

- Small room
- Cozy cabin
- Large hall
- Cathedral-like space
- Cave
- Forest
- Open field
- Underwater-inspired environment
- Spaceship interior
- Medieval tavern

Use original or appropriately licensed impulse responses.

---

# 13. SOUND JOURNEY

Sound Journey allows users to experience a sequence of evolving audio environments.

Create at least 40 curated journeys.

Support durations from short sessions to overnight experiences.

Examples:

- A Journey into Sleep
- Deep Work
- Morning Energy
- Power Nap
- Rainy Reading
- Fantasy Adventure
- Peaceful Meditation
- Overnight Rain
- Space Voyage
- Autumn Evening
- Forest Awakening
- Cozy Winter Night
- The Midnight Train
- Journey Through an Ancient Kingdom

## 13.1 Journey engine

Each journey may contain:

- Multiple stages
- Individual stage durations
- Soundscape changes
- Music changes
- Volume automation
- Effect automation
- Environmental transitions
- Visual transitions
- Event-density changes
- Silence stages
- Fade-out behavior

Transitions must be smooth.

Avoid abrupt gaps between stages.

## 13.2 Journey editor

Implement a premium visual timeline editor.

Support:

- Adding stages
- Removing stages
- Duplicating stages
- Reordering stages
- Dragging stage boundaries
- Adjusting durations
- Selecting soundscapes
- Editing automation curves
- Previewing transitions
- Zooming the timeline
- Undo and redo
- Saving custom journeys
- Importing and exporting journey configurations

The editor must be usable on both mobile and desktop.

Do not require professional audio-production knowledge.

---

# 14. INFINITE MUSIC ENGINE

Infinite Music is a major differentiator.

Create a generative music system capable of producing long-running musical experiences with controlled variation.

The engine must not merely shuffle existing tracks or repeat a short loop.

## 14.1 Required modes

Target at least 15 modes:

1. Infinite Ambient
2. Infinite Lo-fi
3. Infinite Piano
4. Infinite Fantasy
5. Infinite Medieval
6. Infinite Celtic
7. Infinite Space
8. Infinite Meditation
9. Infinite Jazz
10. Infinite Acoustic
11. Infinite Synthwave
12. Infinite Dreamscape
13. Infinite Dark Academia
14. Infinite Cozy
15. Infinite Cinematic

## 14.2 Musical generation

Implement:

- Genre-specific composition rules
- Harmonic progression graphs
- Phrase generation
- Motif development
- Instrument selection
- Arrangement states
- Musical transitions
- Tempo control
- Density control
- Intensity control
- Seeded variation
- Controlled repetition
- Long-term musical evolution

Use stem-based, MIDI-based, synthesis-based, or hybrid approaches.

Select the best architecture through prototyping and listening tests.

Ensure that transitions occur at musically appropriate boundaries.

Avoid:

- Random dissonance
- Abrupt key changes
- Unnatural instrument combinations
- Excessive repetition
- Sudden volume changes
- Mechanical timing
- Incoherent melodies

## 14.3 User controls

Allow users to adjust:

- Genre
- Mood
- Tempo
- Musical complexity
- Melody presence
- Bass presence
- Percussion presence
- Instrument selection
- Ambient texture
- Energy
- Variation frequency
- Environmental sound blending

Offer approachable presets for ordinary users.

Advanced musical controls should remain optional.

## 14.4 Adaptive music

Support rule-based adaptive behavior:

- Morning energy
- Deep focus
- Gentle relaxation
- Sleep drift
- Reading
- Meditation
- Long-duration ambient listening

For sleep, gradually reduce rhythmic complexity and intensity.

For focus, maintain consistent musical energy without excessive distracting transitions.

Do not claim scientifically guaranteed productivity or sleep outcomes.

---

# 15. SOUNDSCAPE STUDIO

Build a powerful but approachable soundscape creation environment.

Support:

- Multi-layer mixer
- Independent layer volume
- Mute
- Solo
- Layer reordering
- Layer grouping
- Stereo balance
- Equalizer
- Filters
- Reverb
- Spatial positioning
- Dynamic events
- Volume automation
- Timeline integration
- Music blending
- Procedural noise
- Personal audio import
- Visual customization
- Preset management

Provide:

- Simple mode
- Advanced mode

Simple mode should allow users to create a beautiful soundscape within seconds.

Advanced mode should expose professional customization without overwhelming beginners.

## 15.1 Mixer interactions

Support:

- Drag-to-reorder layers
- Smooth volume sliders
- Tap to mute
- Long-press contextual menus
- Double-tap to reset values where discoverable
- Expandable advanced controls
- Swipe actions where appropriate
- Multi-select operations
- Duplicate layer
- Replace layer
- Remove layer
- Undo and redo

Provide visible alternatives to gesture-only actions.

Use gentle haptic feedback where supported.

## 15.2 Personal audio import

Allow users to import supported local audio formats.

Support:

- File selection
- Audio preview
- Metadata extraction
- Local storage management
- Loop configuration
- Trimming where practical
- Volume normalization
- Custom categorization
- Mixing with Sonvella assets

Do not upload personal audio.

Do not assume users possess redistribution rights for imported audio.

Keep imported content private unless users explicitly export it.

## 15.3 Sharing and export

Implement:

- Soundscape configuration export
- Soundscape Share Code
- Journey configuration export
- Preset import
- Preset export
- Versioned configuration formats
- Missing-asset handling
- Compatibility validation

Sharing configurations must not require a proprietary backend.

Audio rendering and exporting complete mixed audio files may be offered only when all included assets permit the intended redistribution.

---

# 16. SMART SOUNDSCAPE GENERATOR

Create an intelligent offline soundscape generator.

It must not require a cloud LLM.

Allow users to select:

- Purpose
- Mood
- Environment
- Intensity
- Weather
- Time of day
- Music genre
- Complexity
- Event density
- Duration

Example purposes:

- Sleep
- Focus
- Relax
- Read
- Study
- Work
- Meditate
- Explore
- Write
- Create
- Play tabletop RPGs

Example moods:

- Cozy
- Peaceful
- Dreamy
- Mysterious
- Magical
- Nostalgic
- Melancholic
- Warm
- Refreshing
- Atmospheric

Use metadata, compatibility rules, weighted selection, and audio constraints to generate coherent soundscapes.

Support natural-language-style input where practical.

Example:

"A cozy medieval tavern during a rainy night, with a fireplace and soft lute music."

Implement a local parser using:

- Keywords
- Synonyms
- Semantic categories
- Intent extraction
- Environment mapping
- Mood mapping
- Audio compatibility rules

An optional local language model may be investigated if it provides meaningful improvements without excessive application size, memory usage, or battery consumption.

Do not require a local LLM for basic functionality.

Provide regeneration, partial regeneration, locking selected layers, and adjustable variation.

---

# 17. SLEEP LAB

Implement a complete sleep-oriented experience.

Required features:

- Sleep timer
- Custom timer duration
- Gentle fade-out
- Overnight playback
- Sleep-oriented soundscapes
- Bedtime reminder
- Sleep routine
- Power nap
- Night mode
- OLED black mode
- Low-brightness player
- Sleep journal
- Gentle wake where supported
- Sleep-oriented Sound Journeys
- Recently used sleep presets
- Favorite bedtime environments

The Sleep experience must be extremely simple.

Users should be able to start their preferred sleep environment within one or two interactions.

Do not require navigating complex studio controls before bedtime.

Avoid:

- Bright animations
- Sudden sounds
- Excessive notifications
- Distracting achievements
- Subscription interruptions during active sleep sessions

Do not present sleep journal data as medically measured sleep stages.

Do not claim that playback duration equals actual sleep duration.

Gentle Wake must clearly communicate platform limitations.

Do not claim reliable alarm behavior unless verified on physical devices.

---

# 18. FOCUS LAB

Implement a complete focus and productivity experience.

Required features:

- Pomodoro timer
- Custom work duration
- Custom break duration
- Long breaks
- Deep Work sessions
- Flow Timer
- Open-ended focus sessions
- Focus music
- Focus soundscapes
- Break soundscapes
- Session tags
- Focus goals
- Focus statistics
- Distraction counter
- Focus rituals
- Session history
- Daily, weekly, and monthly summaries

Example tags:

- Coding
- Reading
- Writing
- Studying
- Designing
- Working
- Creative work

Support automatic transitions between focus and break soundscapes.

Timers must remain accurate across background transitions and application restoration.

Use elapsed-time-based logic rather than relying solely on UI timer ticks.

Provide minimal distraction during active sessions.

---

# 19. CALM LAB

Implement:

- Guided breathing
- Box breathing
- Custom breathing patterns
- Meditation timer
- Gentle interval bells
- Body relaxation sessions
- Mood check-ins
- Mood-based recommendations
- Mindful minutes
- Gratitude journal
- Calm rituals
- Ambient visual experiences

Breathing animations must be smooth, gentle, and synchronized with optional audio cues.

Provide visual, audio, and haptic guidance where supported.

Allow users to disable individual guidance methods.

Avoid medical promises.

Provide comfortable breathing defaults and allow users to stop immediately if uncomfortable.

If guided spoken content is produced, use original scripts and appropriately licensed voices.

Do not clone identifiable voices without authorization.

---

# 20. PERSONAL RITUALS & RETENTION

Sonvella should encourage return usage through genuine value rather than manipulative engagement mechanics.

Implement:

- Daily Soundscape
- Weekly Discovery
- Sound of the Day
- Seasonal Collections
- Personal Rituals
- Listening History
- Recently Played
- Favorites
- Personal Sound Profile
- Listening Insights
- Local Recommendations
- Sonvella Wrapped
- Morning routines
- Evening routines
- Bedtime routines
- Focus routines

Do not introduce:

- Virtual currency
- Artificial energy systems
- Punitive streaks
- Loot boxes
- Pressure-based notifications
- Fear-of-missing-out mechanics

Recommendations should use local data and transparent rules.

Allow users to clear their listening history and reset personalization.

---

# 21. VISUAL WORLDS & ART DIRECTION

Visual quality is a release-critical requirement.

Sonvella must look like a premium, carefully art-directed commercial application.

Do not use generic Flutter Material screens as the final visual design.

Do not rely on ordinary card grids, random gradients, inconsistent illustrations, or generic dashboard templates.

Develop a coherent visual identity.

## 21.1 Visual collections

Create original artwork for:

- Cozy environments
- Natural landscapes
- Medieval worlds
- High fantasy
- Dark fantasy
- Science fiction
- Cyberpunk
- Zen environments
- Dreamscapes
- Space environments
- Seasonal environments
- Pixel-art environments
- Minimal abstract environments
- Music album collections

Use AI-generated artwork extensively where appropriate.

Generate original compositions rather than copying identifiable copyrighted artwork.

Maintain consistency within each collection.

## 21.2 Art direction requirements

Artwork should feature:

- Strong composition
- Intentional color palettes
- Atmospheric lighting
- Depth
- Visual storytelling
- Appropriate negative space
- Consistent visual quality
- Suitable cropping for different devices
- Clear text-safe areas
- High-quality thumbnails
- High-quality fullscreen versions

Avoid:

- Obvious AI artifacts
- Unnatural geometry
- Broken architecture
- Unintended text
- Watermarks
- Inconsistent perspective
- Poorly generated objects
- Excessive visual clutter
- Repetitive compositions

Create an artwork review process.

## 21.3 Layered artwork

Where appropriate, generate or separate:

- Background
- Midground
- Foreground
- Sky
- Clouds
- Water
- Lighting
- Fog
- Rain
- Snow
- Fire
- Floating particles
- Decorative elements

Use layered artwork to create depth and subtle movement.

Do not require large prerecorded videos for every environment.

---

# 22. VISUAL ANIMATION ENGINE

Create a reusable visual environment engine.

Support:

- Animated parallax
- Procedural rain
- Procedural snow
- Fog movement
- Fireflies
- Fireplace animation
- Candle animation
- Water movement
- Ocean movement
- Moving clouds
- Stars
- Nebula effects
- Aurora effects
- Gentle lighting transitions
- Neon flicker
- Window condensation
- Steam
- Dust particles
- Falling leaves
- Subtle wind effects
- Audio-reactive visuals
- Day and night transitions

Animations must complement the audio environment.

Do not add animation merely because animation is technically possible.

A sleep scene should feel calm.

A fantasy scene may feel magical.

A cyberpunk scene may feel atmospheric and alive.

A focus scene should avoid distracting movement.

## 22.1 Rendering strategy

Investigate:

- Flutter fragment shaders
- CustomPainter
- GPU-accelerated effects
- Sprite-based effects
- Rive where appropriate
- Lottie where appropriate
- Native rendering where justified

Choose the most efficient technique for each effect.

Avoid unnecessary widget rebuilds.

Avoid excessive overdraw.

Avoid continuous expensive effects when the screen is not visible.

## 22.2 Visual quality modes

Support:

- Full visual quality
- Balanced mode
- Battery saver
- Static artwork
- Reduced motion
- OLED black
- Audio-only mode

Automatically pause or reduce visual rendering when:

- The application enters the background.
- The screen is locked.
- The device is under thermal pressure.
- Battery-saving mode is active where detectable.
- The user enables reduced motion.

---

# 23. PREMIUM UI/UX DESIGN SYSTEM

Create a complete original design system for Sonvella.

The visual experience should feel:

- Calm
- Cinematic
- Elegant
- Atmospheric
- Immersive
- Premium
- Tactile
- Intentional
- Modern
- Emotionally engaging

Avoid:

- Generic SaaS dashboards
- Excessive rounded rectangles
- Excessive glassmorphism
- Unnecessary gradients
- Oversized headings everywhere
- Repetitive card layouts
- Excessive borders
- Cluttered controls
- Decorative elements that reduce usability

## 23.1 Design tokens

Define:

- Brand colors
- Semantic colors
- Surface colors
- Typography
- Type scale
- Spacing scale
- Corner radius system
- Elevation system
- Iconography
- Motion durations
- Motion curves
- Opacity rules
- Artwork treatments
- Responsive breakpoints
- Focus indicators
- Accessibility contrast rules

Support both dark and light appearances where appropriate.

Dark mode should be a first-class experience.

Do not simply invert colors.

## 23.2 Context-aware visual identity

Allow the active soundscape artwork to influence:

- Accent colors
- Player atmosphere
- Subtle gradients
- Background lighting
- Decorative motion

Ensure text readability and visual consistency.

Do not allow arbitrary artwork-derived colors to create inaccessible interfaces.

## 23.3 Responsive layouts

Create distinct layouts for:

- Small phones
- Large phones
- Tablets
- Foldables where practical
- Desktop
- Web

Desktop should support:

- Navigation sidebar
- Expanded content browsing
- Persistent playback controls
- Multi-column studio
- Keyboard shortcuts
- Drag and drop
- Larger timeline editor
- Resizable panels where useful

Do not merely stretch the mobile layout.

---

# 24. MOTION DESIGN, GESTURES & MICRO-INTERACTIONS

Interaction quality is mandatory.

Sonvella must feel exceptionally smooth and responsive.

Every major interaction should have an intentional motion behavior.

## 24.1 Navigation motion

Implement appropriate:

- Shared-element transitions
- Artwork expansion
- Container transformations
- Smooth page transitions
- Context-preserving navigation
- Mini-player expansion
- Fullscreen player collapse
- Modal transitions
- Bottom-sheet transitions
- Crossfade between environments

Maintain spatial continuity.

Users should understand where content came from and where it went.

## 24.2 Playback motion

Include:

- Play and pause transitions
- Animated playback indicators
- Gentle progress updates
- Active-layer feedback
- Audio-reactive accents
- Smooth volume feedback
- Soundscape transition feedback
- Timer progress
- Journey stage transitions

Do not display fake waveforms that imply actual audio analysis unless clearly decorative.

## 24.3 Gesture support

Implement appropriate gestures throughout the application:

- Swipe between related content
- Swipe down to dismiss fullscreen player
- Swipe up to expand mini-player
- Drag to reorder sound layers
- Drag to position spatial audio sources
- Pinch to zoom timelines
- Long-press for contextual actions
- Horizontal drag for timeline editing
- Scrubbing for seekable music
- Drag-and-drop on desktop
- Trackpad scrolling
- Keyboard navigation
- Mouse hover states

Gestures must:

- Be discoverable
- Feel natural
- Have clear visual feedback
- Respect operating-system gestures
- Avoid accidental destructive actions
- Have accessible non-gesture alternatives

Do not overload screens with conflicting gestures.

## 24.4 Haptic feedback

Use subtle haptics for:

- Important selection changes
- Slider snapping
- Layer reordering
- Successful actions
- Timer controls
- Meaningful contextual interactions

Do not vibrate continuously during playback.

Allow users to disable haptics.

## 24.5 Animation performance

Target stable 60 FPS on supported mainstream devices.

Support higher refresh rates where practical.

Use frame profiling.

Do not claim 120 FPS without measurement.

Prioritize:

- Smooth scrolling
- Responsive gestures
- Stable frame pacing
- Low input latency
- Efficient image loading
- Minimal layout thrashing
- Reduced shader compilation stutter
- Appropriate animation caching

Support reduced-motion accessibility preferences.

---

# 25. INFORMATION ARCHITECTURE & NAVIGATION

Use the following five primary destinations as the starting point:

1. Home
2. Explore
3. Studio
4. Rituals
5. Library

Adapt the navigation structure if research and usability testing demonstrate a better solution.

## 25.1 Home

Include:

- Continue listening
- Recommended soundscape
- Quick Sleep
- Quick Focus
- Quick Calm
- Daily Soundscape
- Featured Living Worlds
- Recently played
- Personalized recommendations
- Favorite shortcuts

The home screen should immediately communicate the identity of Sonvella.

Avoid making it feel like a crowded content marketplace.

## 25.2 Explore

Include:

- Living Worlds
- Soundscapes
- Music
- Natural sounds
- Fantasy
- Science fiction
- ASMR
- Noise
- Sound Journeys
- Infinite Music
- Seasonal collections
- Search
- Filters
- Curated collections

Support meaningful browsing and discovery.

## 25.3 Studio

Include:

- Quick Mixer
- Advanced Mixer
- Spatial Studio
- Journey Editor
- Smart Generator
- Infinite Music customization
- Personal audio
- Saved projects

## 25.4 Rituals

Include:

- Sleep Lab
- Focus Lab
- Calm Lab
- Personal routines
- Reminders
- Session history
- Relevant insights

## 25.5 Library

Include:

- Favorites
- Saved soundscapes
- Saved journeys
- Music playlists
- Personal audio
- Downloads
- Listening history
- Collections

## 25.6 Global mini-player

Implement a persistent mini-player when audio is active.

Support:

- Play and pause
- Current title
- Artwork
- Timer indicator
- Expand gesture
- Appropriate contextual controls

The mini-player must not obstruct navigation or important content.

---

# 26. NOW PLAYING EXPERIENCE

The fullscreen player is a flagship screen.

It must feel like entering an environment.

Include:

- Immersive fullscreen artwork
- Appropriate animated environmental effects
- Beautiful typography
- Clear playback controls
- Soundscape title
- Collection information
- Favorite action
- Timer
- Volume
- Mixer access
- Visual mode
- Spatial controls where relevant
- Journey stage information where relevant
- Music progress where relevant

Provide multiple viewing modes:

- Immersive
- Minimal
- Sleep
- Studio
- Ambient Display

Allow users to hide controls during immersive playback.

Restore controls with an intuitive tap or gesture.

Maintain readable controls across different artwork.

Use graceful transitions between mini-player and fullscreen player.

---

# 27. SEARCH, DISCOVERY & CONTENT ORGANIZATION

Implement a comprehensive local search system.

Support:

- Audio titles
- Music titles
- Soundscape names
- World names
- Genres
- Instruments
- Moods
- Environments
- Weather
- Use cases
- Tags
- Synonyms

Provide filters for:

- Free and Premium
- Downloaded
- Favorites
- Duration
- Intensity
- Music presence
- Environmental sounds
- Dynamic worlds
- Spatial support
- Sleep suitability
- Focus suitability
- Content category

Search should remain responsive with thousands of assets.

Provide thoughtful empty states and useful suggestions.

Do not require network access for local library search.

---

# 28. ONBOARDING & FIRST-RUN EXPERIENCE

Create a premium onboarding experience.

The user should experience the product before being asked to subscribe.

Suggested flow:

1. Beautiful brand introduction.
2. Select primary goals.
3. Select preferred sound environments.
4. Select preferred music styles.
5. Preview a personalized soundscape.
6. Introduce simple mixing.
7. Explain offline playback and privacy.
8. Enter the application.

Allow users to skip onboarding.

Do not force unnecessary permissions.

Request notification permissions only when users enable relevant reminders.

Do not immediately display an aggressive subscription paywall.

Use interactive audio previews.

Keep previews quiet and comfortable.

Explain how to:

- Play a soundscape
- Adjust layers
- Use sleep timer
- Save favorites
- Download content
- Create a personal mix
- Use Living Worlds
- Explore Infinite Music

Provide contextual guidance later instead of explaining every advanced feature during onboarding.

---

# 29. SETTINGS & HELP CENTER

Create a comprehensive and well-organized settings experience.

## 29.1 Playback settings

- Default playback volume
- Fade-in duration
- Fade-out duration
- Resume behavior
- Audio interruption behavior
- Headphone disconnection behavior
- Audio quality
- Maximum simultaneous layers where appropriate
- Spatial audio preferences
- Background playback preferences

## 29.2 Appearance settings

- Theme
- Dark mode
- Light mode
- Follow system
- Dynamic artwork colors
- Visual quality
- Animation intensity
- Reduced motion
- OLED mode
- Haptics
- Text size where appropriate

## 29.3 Storage settings

- Downloaded packs
- Storage usage
- Cache usage
- Personal audio storage
- Remove unused downloads
- Download quality
- Wi-Fi-only downloads
- Storage cleanup

## 29.4 Privacy settings

- Listening history
- Personalization
- Clear history
- Reset recommendations
- Export personal data
- Delete local data
- Optional diagnostic preferences

## 29.5 Subscription settings

- Current plan
- Manage subscription
- Restore purchases
- Subscription status
- Renewal information where available
- Premium feature explanation

## 29.6 Backup settings

- Manual backup
- Restore backup
- Export settings
- Import settings
- Export presets
- Export journeys
- Optional user-owned cloud backup

## 29.7 Help and support

Create a searchable Help Center.

Include:

- Getting started
- Playback troubleshooting
- Background playback
- Sleep timer
- Focus sessions
- Soundscape Studio
- Living Worlds
- Spatial audio
- Infinite Music
- Sound Journey
- Downloads
- Storage
- Backup and restore
- Subscription management
- Purchase restoration
- Privacy
- Audio licensing
- Accessibility

Include:

- About Sonvella
- Version information
- Changelog
- Privacy Policy
- Terms of Use
- Sound Credits
- Open Source Licenses
- Contact support

Help content must describe actual implemented functionality.

Do not generate instructions for features that do not exist.

---

# 30. FREE & PREMIUM SUBSCRIPTION

Sonvella uses an advertisement-free freemium subscription model.

Both Free and Premium must contain zero advertisements.

## 30.1 Pricing

Initial pricing targets:

- Monthly: USD 2.99
- Yearly: USD 19.99
- Optional seven-day free trial for eligible users

Use actual store-provided localized prices.

Do not hardcode displayed purchase prices.

Configure trial eligibility according to store capabilities.

## 30.2 Free tier

Target:

- 100 audio assets, including approximately 15 music tracks
- 60 curated soundscapes
- Five Living Worlds
- Six simultaneous mixer layers on supported devices
- Basic stereo controls
- Basic dynamic environments
- Selected Infinite Music modes
- Basic Sound Journeys
- Sleep timer
- Background playback
- Pomodoro
- Breathing tools
- Ten custom soundscape presets
- Three custom rituals
- Basic visual themes
- Basic audio effects
- Personal audio import
- Favorites
- Listening history
- Backup and restore
- Basic smart generator
- No advertisements

## 30.3 Premium tier

Unlock:

- Complete audio library
- Complete music library
- Complete soundscape library
- All Living Worlds
- All Sound Journeys
- All Infinite Music modes
- Up to 24 mixer layers on capable devices
- Advanced DSP effects
- Advanced spatial audio
- Advanced dynamic weather
- Custom journey timeline
- Unlimited personal presets
- Unlimited rituals
- Advanced visual worlds
- Advanced generator
- Advanced listening insights
- Advanced personalization
- New premium collections
- Additional music customization

## 30.4 Monetization experience

Create an elegant, transparent paywall.

Clearly explain:

- What Premium includes
- Monthly price
- Yearly price
- Billing period
- Trial conditions
- Renewal behavior
- Cancellation process
- Restore purchases

Do not:

- Hide the close button.
- Use fake countdowns.
- Fabricate discounts.
- Misrepresent annual billing as monthly billing.
- Interrupt active sleep sessions.
- Interrupt active focus sessions.
- Remove basic playback functionality to pressure users.
- Display misleading subscription savings.

## 30.5 Entitlement architecture

Use official platform purchase mechanisms.

Implement:

- Purchase initiation
- Purchase pending states
- Purchase success
- Purchase cancellation
- Purchase failure
- Purchase restoration
- Subscription renewal handling
- Expiration handling
- Refund or revocation handling where available
- Offline entitlement caching
- Appropriate entitlement refresh
- Clear error recovery

Investigate StoreKit and Google Play Billing requirements.

A backend-free subscription architecture has limitations in server-side validation, fraud prevention, real-time renewal handling, and cross-platform entitlement synchronization.

Document these limitations.

Do not fabricate secure server-side verification when no server exists.

Do not claim that subscriptions purchased on one platform automatically transfer to another platform without an implemented and verified entitlement mechanism.

When Premium expires, preserve user-created projects and data.

Gracefully restrict premium playback or editing capabilities without deleting the user's work.

---

# 31. OFFLINE CONTENT PACKS & STORAGE

Sonvella should not require users to download the complete library during initial installation.

Create modular content packs.

Potential packs:

- Starter Pack
- Natural Sounds
- Rain Collection
- Cozy Collection
- Fantasy Collection
- Medieval Collection
- Science Fiction Collection
- Cyberpunk Collection
- ASMR Collection
- Music Collection
- Infinite Music Instruments
- Spatial Audio Resources
- Visual Worlds
- Seasonal Collections

Target a reasonably sized initial installation.

The complete library may reach several hundred megabytes or exceed one gigabyte depending on final audio quality and content duration.

Do not sacrifice audio quality merely to meet an arbitrary size target.

Investigate official store-managed asset delivery mechanisms and their current limitations.

Evaluate:

- Google Play Asset Delivery
- Apple-supported asset delivery mechanisms
- Windows packaging and content distribution
- Web caching and storage limitations

Do not assume identical content delivery mechanisms across platforms.

If a platform cannot support the preferred backend-free content delivery architecture, document the limitation and choose a practical alternative.

## 31.1 Download manager

Support where applicable:

- Download progress
- Pause
- Resume
- Cancel
- Retry
- Integrity verification
- Pack versioning
- Storage estimates
- Remove downloads
- Wi-Fi-only preference
- Missing asset recovery

Never show fake download progress.

Downloaded content should remain playable offline subject to legitimate entitlement rules.

---

# 32. LOCAL DATA, BACKUP & RESTORE

Use a robust local-first persistence architecture.

Store:

- User preferences
- Favorites
- Listening history
- Soundscape projects
- Music preferences
- Journey projects
- Rituals
- Journals
- Focus sessions
- Download metadata
- Personal audio references
- Entitlement cache

Implement:

- Schema versioning
- Database migrations
- Transactional writes
- Corruption recovery
- Backup validation
- Import validation
- Restore preview
- Duplicate handling
- Safe restoration
- Export format documentation

Support manual backup and restore.

Investigate optional user-owned cloud backup:

- Google Drive on Android
- iCloud on iOS
- User-selected folders on desktop

Cloud backup must not be required for basic functionality.

Do not introduce a proprietary sync backend.

Do not assume automatic Android-to-iOS synchronization between unrelated cloud providers.

Distinguish backup from real-time synchronization.

Preserve local functionality when cloud access is unavailable.

---

# 33. NATIVE PLATFORM INTEGRATIONS

Implement or evaluate:

- Lock-screen media controls
- Android media notifications
- Android foreground playback service
- iOS background audio
- Bluetooth controls
- Headphone controls
- System media metadata
- Home Screen Widgets
- Android Quick Settings
- Siri Shortcuts
- App Intents where appropriate
- Sleep timer widgets
- Quick-play shortcuts
- AirPlay where supported
- Chromecast where technically suitable

Future integrations to evaluate:

- Apple Watch remote control
- Wear OS remote control
- Android Auto
- CarPlay

Do not implement unsupported or unauthorized platform capabilities.

Do not promise compatibility until tested.

Do not delay core release merely to include optional future integrations.

---

# 34. LOCALIZATION & INTERNATIONALIZATION

Design Sonvella for an international audience.

English is the primary initial language.

Vietnamese must receive high-quality localization.

Prepare architecture for additional languages, including:

- Spanish
- Portuguese
- French
- German
- Italian
- Japanese
- Korean
- Chinese Simplified
- Chinese Traditional
- Indonesian
- Thai
- Arabic
- Other relevant markets

Use localization resources rather than hardcoded UI strings.

Support:

- Locale-aware formatting
- Localized durations
- Localized dates
- Localized store pricing
- Pluralization
- Long translated strings
- Right-to-left layout readiness
- Appropriate font fallback

AI may assist translation.

Review translations for natural wording and contextual accuracy.

Do not blindly ship low-quality machine translations.

---

# 35. ACCESSIBILITY

Accessibility is mandatory.

Support:

- Screen readers
- Semantic labels
- Accessible playback controls
- Accessible sliders
- Keyboard navigation
- Visible focus indicators
- Sufficient contrast
- Dynamic text sizing
- Reduced motion
- Non-gesture alternatives
- Color-independent status indicators
- Comfortable touch targets
- Accessible error messages

Spatial audio editing must provide accessible alternative controls.

Timeline editing must not rely exclusively on drag gestures.

Breathing exercises should offer alternative audio or visual guidance.

Ensure the application remains usable when animations are disabled.

---

# 36. PERFORMANCE & BATTERY OPTIMIZATION

Performance must be measured rather than assumed.

Profile:

- Application startup
- Time to first audio playback
- Scrolling performance
- Animation frame times
- Audio callback timing
- Audio underruns
- Memory usage
- CPU usage
- GPU usage
- Thermal behavior
- Battery consumption
- Background playback
- Multi-layer mixing
- DSP processing
- Spatial rendering
- Infinite Music generation
- Large library search
- Artwork loading
- Content downloads

Create benchmark scenarios:

- One audio layer
- Six audio layers
- Twelve audio layers
- Twenty-four audio layers
- Multi-layer playback with DSP
- Spatial audio playback
- Infinite Music
- Animated Living World
- Overnight playback
- Background playback with screen locked

Test across low-end, mid-range, and high-end devices where available.

Implement adaptive processing quality.

Prioritize uninterrupted audio over expensive visual effects.

Avoid battery-draining background rendering.

Investigate and eliminate memory leaks.

Do not report unmeasured performance results as verified.

---

# 37. PRIVACY & SECURITY

Sonvella must respect user privacy.

Do not collect unnecessary personal information.

Do not require microphone access for ordinary playback.

Do not transmit personal audio.

Do not transmit journals or mood entries without explicit user-controlled functionality.

Do not use advertising trackers.

Do not embed hidden analytics.

If optional diagnostics are introduced, minimize data collection and provide appropriate disclosure and controls.

Secure:

- Backup files where encryption is offered
- Purchase-related data
- Imported configurations
- Local file handling
- Content manifests
- Download integrity
- External links

Validate all imported files and configurations.

Prevent:

- Path traversal
- Malformed configuration crashes
- Excessive memory allocation from imported files
- Unsupported media handling failures
- Unsafe archive extraction

Create accurate privacy documentation.

---

# 38. TESTING & QUALITY ASSURANCE

Create a comprehensive testing strategy.

## 38.1 Unit tests

Cover:

- Audio state
- Mixer calculations
- Soundscape configuration
- Dynamic event scheduling
- Procedural generation
- Music generation rules
- Journey timing
- Sleep timer
- Focus timer
- Local persistence
- Entitlement logic
- Import and export
- Backup and restore
- Asset validation

## 38.2 Integration tests

Cover:

- Audio playback
- Multi-layer mixing
- Background transitions
- Playback interruption
- Soundscape transitions
- Journey execution
- Content downloads
- Purchase flow
- Restore purchases
- Subscription expiration
- Database migrations
- Backup restoration

## 38.3 UI tests

Cover:

- Onboarding
- Home
- Explore
- Search
- Player
- Studio
- Spatial editor
- Journey editor
- Sleep Lab
- Focus Lab
- Calm Lab
- Library
- Settings
- Help Center
- Paywall
- Download manager

## 38.4 Visual regression testing

Generate screenshots across:

- Small phones
- Large phones
- Tablets
- Desktop
- Light mode
- Dark mode
- Large text
- Different languages
- Empty states
- Error states
- Loading states
- Premium states
- Free states

Inspect screenshots visually.

Do not rely exclusively on successful screenshot generation.

Fix:

- Clipping
- Overflow
- Incorrect alignment
- Inconsistent spacing
- Unreadable text
- Poor contrast
- Broken artwork
- Awkward responsive layouts
- Visual inconsistency

## 38.5 Audio regression testing

Create automated and listening-based tests for:

- Loop transitions
- Crossfades
- Clicks
- Pops
- Clipping
- Volume changes
- Dynamic event scheduling
- Audio interruptions
- Long playback sessions
- Music transitions
- Spatial positioning
- Timer fade-out
- Resource usage

Perform extended-duration playback tests.

Overnight playback must be tested as an actual long-running scenario where practical.

---

# 39. MARKETING & STORE ASSETS

Create original commercial-quality marketing assets.

Include:

- Application icon
- Brand wordmark
- Adaptive Android icon
- iOS icon
- Splash experience
- Feature graphics
- Store screenshots
- Tablet screenshots
- Promotional artwork
- Social media artwork
- Website hero artwork
- Premium subscription illustrations
- Short promotional video concepts

Use AI-generated artwork where appropriate.

Store screenshots must show actual implemented application screens.

Do not advertise unavailable functionality.

Prepare marketing around the following unique selling propositions:

1. Living Worlds
2. Infinite Music
3. Spatial Audio
4. Sound Journey
5. Dynamic Weather
6. Soundscape Studio
7. Visual Worlds
8. Personal Rituals
9. Offline Experience
10. Zero Ads

Create store descriptions emphasizing immersive experiences, personalization, original content, and uninterrupted listening.

Avoid unsupported health claims.

Verify current store metadata requirements before submission.

---

# 40. DEVELOPMENT PHASES

Execute the project through structured phases.

## Phase 0 — Research and technical validation

- Competitor analysis
- Product requirements
- Audio architecture evaluation
- Native playback prototype
- DSP feasibility
- Licensing strategy
- Music production experiments
- AI model evaluation
- Content delivery evaluation
- Subscription architecture evaluation

## Phase 1 — Audio foundation

- Multi-layer engine
- Playback state
- Seamless loops
- Background playback
- Media controls
- Volume management
- Audio interruptions
- Performance profiling

## Phase 2 — Production pipeline

- Audio Asset Registry
- License validation
- Procedural noise generation
- Music composition pipeline
- MIDI rendering
- Audio mastering
- Content pack builder
- Quality validation

## Phase 3 — Design system and core experience

- Brand identity
- Design tokens
- Navigation
- Home
- Explore
- Library
- Player
- Motion system
- Responsive layouts

## Phase 4 — Content production

- Natural sounds
- Cozy sounds
- Fantasy sounds
- Science-fiction sounds
- ASMR
- Noise
- Music
- Artwork
- Curated soundscapes

## Phase 5 — Visual Worlds

- Layered artwork
- Environmental animations
- Shader effects
- Parallax
- Immersive player
- Battery-saving modes

## Phase 6 — Studio

- Mixer
- Advanced controls
- Presets
- Personal audio
- Import and export
- Smart Generator

## Phase 7 — Sleep, Focus and Calm

- Sleep Lab
- Focus Lab
- Calm Lab
- Rituals
- Timers
- Reminders
- History

## Phase 8 — Living Worlds

- Dynamic events
- Weather states
- Time-of-day states
- Environmental transitions
- World content production

## Phase 9 — Sound Journey

- Journey engine
- Timeline editor
- Automation
- Curated journeys

## Phase 10 — Spatial Audio

- Spatial rendering
- Position editor
- Acoustic environments
- Headphone mode
- Performance optimization

## Phase 11 — Infinite Music

- Composition engine
- Arrangement engine
- Genre profiles
- Musical variation
- Adaptive music
- User customization

## Phase 12 — Subscription and platform integration

- Free and Premium entitlements
- Purchase flows
- Restoration
- Content packs
- Widgets
- Native integrations
- Backup and restore

## Phase 13 — Product polish

- Onboarding
- Help Center
- Settings
- Accessibility
- Localization
- Motion refinement
- Visual consistency
- Audio refinement

## Phase 14 — Release validation

- Automated tests
- Physical-device testing
- Performance profiling
- Long playback testing
- Licensing audit
- Store compliance review
- Marketing assets
- Release builds

Do not treat these phases as permission to omit later functionality.

They establish implementation order and technical dependencies.

Continue autonomously through all feasible phases.

---

# 41. AUTONOMOUS EXECUTION RULES

Maintain project documentation throughout development.

Create:

- PRODUCT_SPEC.md
- ARCHITECTURE.md
- AUDIO_ENGINE.md
- MUSIC_PRODUCTION.md
- ASSET_PIPELINE.md
- LICENSE_POLICY.md
- DESIGN_SYSTEM.md
- MOTION_GUIDELINES.md
- CONTENT_CATALOG.md
- SUBSCRIPTION_ARCHITECTURE.md
- PLATFORM_SUPPORT.md
- PERFORMANCE_REPORT.md
- TEST_REPORT.md
- RELEASE_CHECKLIST.md
- IMPLEMENTATION_STATUS.md
- DECISION_LOG.md
- KNOWN_LIMITATIONS.md

Keep documentation synchronized with actual implementation.

Maintain a feature status system:

- Planned
- In progress
- Implemented
- Tested
- Verified on physical device
- Blocked
- Deferred

Do not mark a feature complete merely because:

- A UI exists.
- A button exists.
- A mock service exists.
- A test uses fake data.
- A screenshot exists.
- A build succeeds.

A feature is complete only when its intended behavior is implemented and appropriately validated.

When encountering blockers:

1. Investigate the root cause.
2. Evaluate alternatives.
3. Implement a suitable fallback where possible.
4. Document limitations.
5. Continue with independent work.

Do not silently remove agreed features.

Do not silently reduce content targets.

Do not fabricate test results.

Do not claim physical-device verification without access to an actual device.

---

# 42. FINAL DEFINITION OF DONE

Sonvella is considered commercially ready only when:

- Core playback is reliable.
- Background playback works on supported platforms.
- Audio transitions are smooth.
- Multi-layer mixing is stable.
- The library contains meaningful, high-quality content.
- Music is genuinely coherent and enjoyable.
- Every shipped asset has verified provenance.
- Living Worlds behave dynamically.
- Sound Journeys transition correctly.
- Infinite Music produces meaningful musical variation.
- Spatial audio functionality is accurately represented.
- The visual identity is distinctive.
- Artwork is polished and consistent.
- Animations are smooth and purposeful.
- Gestures are responsive and discoverable.
- The application is accessible.
- Free users receive a valuable experience.
- Premium offers meaningful additional value.
- Subscription functionality is real and transparent.
- Offline functionality works as documented.
- Backup and restore are reliable.
- No production placeholders remain.
- No advertisements exist.
- No unauthorized copyrighted assets exist.
- No unsupported medical claims exist.
- Known platform limitations are documented.
- Release builds are validated.
- Store assets accurately represent the product.

If a requirement cannot be fully achieved, explicitly document the remaining work and do not falsely claim completion.

---

# 43. FINAL CREATIVE DIRECTION

Sonvella should feel like a place users return to, not merely a tool they open.

When a user enters a rainy cabin, the rain should feel alive.

When a user enters a medieval tavern, the environment should feel believable.

When a user enters deep space, the audio and visuals should create a sense of atmosphere and scale.

When a user listens to music, it should feel composed rather than randomly generated.

When a user touches a control, the interface should respond immediately and elegantly.

When a user closes their eyes, the audio should remain immersive.

When a user returns the next day, the experience should feel familiar but capable of meaningful variation.

Use AI aggressively to improve production efficiency, creativity, asset diversity, and implementation quality.

Do not use AI as an excuse for low-quality content.

Do not build a generic sleep sound application.

Build a premium immersive audio product with a recognizable identity, professional sound quality, exceptional interaction design, and a sustainable foundation for years of future content expansion.

**SONVELLA**

**Sound becomes a world.**

Begin by inspecting the existing development environment, conducting technical and competitor research, establishing the project architecture, validating the audio production strategy, and then proceeding autonomously through implementation.

Do not stop after producing a plan.

Build the product.
