# Motion and gestures

Each listening entry selects artwork, crop, accent and painter through `ListeningVisual`. Aria uses warm light drift and slowly rising particles. Field wind uses broad lateral haze. Rainfall uses fine streaks, with gentler movement in the soundscape. The compact player uses a still cover. The full player stops painting when playback pauses, the route's tickers are disabled, the app loses its active lifecycle state or reduced motion is enabled. Use a painter-wide repaint boundary and refresh real decoder time independently of motion.

The observatory is visually quiet while idle. Rain belongs to the world and indicates weather. It must not appear as a measurement of audio energy. Give controls immediate visual feedback and smooth audio changes independently from UI repaint cadence.

| Interaction | Motion intent | Acceptance |
|---|---|---|
| Start, pause and change gains | Change transport on confirmed state. Smooth audible gain at the engine. | Slow or failed startup shows a recoverable state. Check transitions in recorded output. |
| Enter or leave a world | Keep the same artwork and playback position. Use expansion/shared elements where navigation permits. | Back navigation preserves context and focus. Skip decorative motion on request. |
| Tweak, reorder or move a layer | Show direct visual tracking; add optional discrete haptics on supported hardware. | Provide labeled keyboard/buttons for every gesture and a haptics setting before broad adoption. |
| Breathe or change stages | Update a cue at the real phase boundary. Ramp the journey mix smoothly and release control at the end. | A resumed tab derives its current phase from elapsed time. Stop is immediately available. |
| Hide or background an environment | Suspend environmental tickers. Preserve independent audio lifecycle. | Trace hidden, locked, reduced-motion, static and battery-saver states separately. |

Signature motion, 28 November 2026: **the window opens.** One spring-driven controller (critically damped, no overshoot) moves the player between bar and stage; the artwork flies from the bar cover (or the tapped row's cover) to the stage art while its corners relax from 8 to 20 px, the stage fades in over the second half and the phone navigation slides away. Drags follow the finger and fling with their velocity. Sections fade through each other (280 ms). Strands drift only while audio plays and ease to programmatic level changes (journey stages, loaded mixes) over 650 ms; a drag follows exactly. The breathing orb scales over the real phase length. Reduced motion: every change is instant and the drifts stop. Tickers run only when the stage is at rest and the app is resumed.

Target 60 FPS on supported mainstream devices. Fullscreen/mini-player continuity, layered parallax, adaptive quality, haptic preferences and high-refresh behavior require device and frame-profile sign-off. The current rendering implementation is in `lib/design.dart`.
