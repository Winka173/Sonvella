# Audio engine V2

Rain Observatory includes two live stereo perspectives. Under shelter sends the rain fader to a close roof/gutter voice and a low-passed exterior rain voice. Wind has its own low-pass and gain. The original open-air routing is available from Studio. Perspective transitions fade each parameter in the current playback session. Audition and solo use the dedicated source path. [Research and implementation](AUDIO_DEPTH_RESEARCH.md)

Use the existing SoLoud transport and gain ramps across field rain, field wind and optional piano. Keep independently clocked whole-file loops and preserve v1 mix-code slots. The journey's music level follows the listener's starting piano level, so a silent music slot stays silent through all stages. The source edition has 48 kHz stereo output. SoLoud remains responsible for device rate negotiation.

Next P1 changes are a playback clock, distance-aware event metadata and an immutable source schedule. Establish measured joins, output headroom and device interruption behavior before adding convolution or spatial dependencies. Separate diffuse beds from directional event voices. Monitor memory because the full piano performance is decoded alongside two longer environmental assets. [Runtime source](../lib/audio_backend.dart) · [Existing feasibility](AUDIO_ENGINE.md) · [P1 design](SPATIAL_AUDIO_ARCHITECTURE.md)
