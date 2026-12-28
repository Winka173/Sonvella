# Motion and gestures

Each recording, ritual and journey stage has its own painting through `ArtSlot` (`lib/scene/art.dart`). `LivingScene` (`lib/scene/living.dart`, `shaders/living.frag`) brings it to life at the levels heard; `lib/scene/places.dart` says what moves in each painting and `assets/art/maps/` (made by `tools/art/scene_maps.py`) says where. A picture change crossfades over 900 ms and the frame drifts slowly while sound plays. The lamps burn down with the sleep timer and the stage dims with the audio fade (`lib/scene/sleep_moon.dart`). It draws at most 30 frames a second and none when paused, hidden, covered or under reduced motion. The contract is `docs/UX_REDESIGN.md` §14. Refresh real decoder time independently of motion.

The observatory is visually quiet while idle. Rain belongs to the world and indicates weather. It must not appear as a measurement of audio energy. Give controls immediate visual feedback and smooth audio changes independently from UI repaint cadence.

| Interaction | Motion intent | Acceptance |
|---|---|---|
| Start, pause and change gains | Change transport on confirmed state. Smooth audible gain at the engine. | Slow or failed startup shows a recoverable state. Check transitions in recorded output. |
| Enter or leave a world | Keep the same artwork and playback position. Use expansion/shared elements where navigation permits. | Back navigation preserves context and focus. Skip decorative motion on request. |
| Tweak, reorder or move a layer | Show direct visual tracking; add optional discrete haptics on supported hardware. | Provide labeled keyboard/buttons for every gesture and a haptics setting before broad adoption. |
| Breathe or change stages | Update a cue at the real phase boundary. Ramp the journey mix smoothly and release control at the end. | A resumed tab derives its current phase from elapsed time. Stop is immediately available. |
| Hide or background an environment | Suspend environmental tickers. Preserve independent audio lifecycle. | Trace hidden, locked, reduced-motion, static and battery-saver states separately. |

Signature motion, 28 November 2026: **the window opens.** One spring-driven controller (critically damped, no overshoot) moves the player between bar and stage; the artwork flies from the bar cover (or the tapped row's cover) to the stage art while its round corners open until it is the stage's painting, edge to edge, the stage fades in over the second half and the phone navigation slides away. Drags follow the finger and fling with their velocity. Sections fade through each other (280 ms). Strands drift only while audio plays and ease to programmatic level changes (journey stages, loaded mixes) over 650 ms; a drag follows exactly. The breath (`BreathPace`) moves the whole picture over the real phase length. Reduced motion: every change is instant and the drifts stop. Tickers run only when the stage is at rest and the app is resumed.

Target 60 FPS on supported mainstream devices. Fullscreen/mini-player continuity, layered parallax, adaptive quality, haptic preferences and high-refresh behavior require device and frame-profile sign-off. The current rendering implementation is in `lib/design.dart`.
