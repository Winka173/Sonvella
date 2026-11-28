# Pack cover brief for Codex

One cover per downloadable pack in `content/release-plan.json`. Until a cover exists the app falls back to the Rain Observatory or Aria painting (`ArtShelf.resolveCatalog` in `lib/scene/art.dart`), so nothing goes blank. Nothing here is audio.

## Delivery rules

- Same rules as [the art brief](ART_BRIEF.md): write to `art/codex/<target path>` first, keep the lossless PNG master at `art/codex/content/artwork_sources/<name>.png`, add a registry row (template in ART_BRIEF.md) to `assets/registry/art.json` with real hashes and the full prompt, and leave the review fields `pending`.
- Size and format: 1600x900 WebP (quality about 88), RGB, opaque. The app looks for `assets/art/pack_<slot>.webp`, where `<slot>` is the pack's `art` id with dots and hyphens turned into underscores (for example `pack.nature-rain` becomes `assets/art/pack_nature_rain.webp`).
- Style: the shared night-sky style and palette in ART_BRIEF.md (deep navy and ink ground, soft moonlight, one warm light at most, painterly, light grain). Keep the focal point inside the centre 900x900 square, nothing important within 6 percent of an edge.
- No text, letters, numbers, logos, borders, people or faces.

## Covers

### 1. Nature Essentials I (Thiên nhiên cơ bản I)
- Pack `free_nature_1` (free, 14 recordings); art slot `pack.free-nature-1`; path `assets/art/pack_free_nature_1.webp`, master `content/artwork_sources/pack_free_nature_1.png`, 1600x900.
- Shows: one night-sky scene: steady rain over a dark meadow below the observatory, puddles holding moonlight. Quiet secondary hints, never a collage: a distant storm front over the ridge, one soft flash inside the clouds, rain sheets; a moonlit shoreline with slow waves folding onto dark sand and a stream meeting the sea.

### 2. Nature Essentials II (Thiên nhiên cơ bản II)
- Pack `free_nature_2` (free, 5 recordings); art slot `pack.free-nature-2`; path `assets/art/pack_free_nature_2.webp`, master `content/artwork_sources/pack_free_nature_2.png`, 1600x900.
- Shows: one night-sky scene: a moonlit shoreline with slow waves folding onto dark sand and a stream meeting the sea.

### 3. Nature Essentials III (Thiên nhiên cơ bản III)
- Pack `free_nature_3` (free, 5 recordings); art slot `pack.free-nature-3`; path `assets/art/pack_free_nature_3.webp`, master `content/artwork_sources/pack_free_nature_3.png`, 1600x900.
- Shows: one night-sky scene: a moonlit shoreline with slow waves folding onto dark sand and a stream meeting the sea. Quiet secondary hints, never a collage: tall forest at night, moonlight through layered canopy, a narrow path.

### 4. Nature Essentials IV (Thiên nhiên cơ bản IV)
- Pack `free_nature_4` (free, 13 recordings); art slot `pack.free-nature-4`; path `assets/art/pack_free_nature_4.webp`, master `content/artwork_sources/pack_free_nature_4.png`, 1600x900.
- Shows: one night-sky scene: tall forest at night, moonlight through layered canopy, a narrow path. Quiet secondary hints, never a collage: a quiet marsh at dusk turning to night, reeds and a heron silhouette far away; mist and wind crossing an open field, grasses bent under a pale moon.

### 5. Cozy Essentials I (Ấm cúng cơ bản I)
- Pack `free_cozy_1` (free, 14 recordings); art slot `pack.free-cozy-1`; path `assets/art/pack_free_cozy_1.webp`, master `content/artwork_sources/pack_free_cozy_1.png`, 1600x900.
- Shows: one night-sky scene: a stone hearth glowing in a dark room, the only warm light in the frame. Quiet secondary hints, never a collage: a small café window at night, warm light, empty cups on the sill, rain outside; tall bookshelves under a reading lamp, a moonlit arched window.

### 6. Cozy Essentials II (Ấm cúng cơ bản II)
- Pack `free_cozy_2` (free, 12 recordings); art slot `pack.free-cozy-2`; path `assets/art/pack_free_cozy_2.webp`, master `content/artwork_sources/pack_free_cozy_2.png`, 1600x900.
- Shows: one night-sky scene: tall bookshelves under a reading lamp, a moonlit arched window. Quiet secondary hints, never a collage: a sleeping house with one lit window, a clock and a kettle seen through the glass; a night train crossing a viaduct, lit carriages small against the stars.

### 7. Noise Essentials (Tiếng ồn cơ bản)
- Pack `free_noise` (free, 14 recordings); art slot `pack.free-noise`; path `assets/art/pack_free_noise.webp`, master `content/artwork_sources/pack_free_noise.png`, 1600x900.
- Shows: one night-sky scene: a deep brown-violet night over warm low hills, very soft. Quiet secondary hints, never a collage: an even starfield fading into a bright soft haze; a pink-tinted dusk sky over still water, very even and calm.

### 8. Textures and Worlds Sampler (Tuyển chọn chất liệu và thế giới)
- Pack `free_sampler` (free, 8 recordings); art slot `pack.free-sampler`; path `assets/art/pack_free_sampler.webp`, master `content/artwork_sources/pack_free_sampler.png`, 1600x900.
- Shows: one night-sky scene: floating islands with waterfalls under a starry sky, a distant glowing tower. Quiet secondary hints, never a collage: a stone village and keep under the moon, lanterns in the square; raindrops tapping on a wooden windowsill, close and quiet.

### 9. Music Essentials (Âm nhạc cơ bản)
- Pack `free_music` (free, 15 recordings); art slot `pack.free-music`; path `assets/art/pack_free_music.webp`, master `content/artwork_sources/pack_free_music.png`, 1600x900.
- Shows: one night-sky scene: an upright piano under a moonlit window, the lid open. Quiet secondary hints, never a collage: a calm horizon of layered clouds lit by moonlight; a desk by a window at night, a small lamp, rain on the glass.

### 10. Rain (Mưa)
- Pack `nature_rain` (premium, 19 recordings); art slot `pack.nature-rain`; path `assets/art/pack_nature_rain.webp`, master `content/artwork_sources/pack_nature_rain.png`, 1600x900.
- Shows: one night-sky scene: steady rain over a dark meadow below the observatory, puddles holding moonlight.

### 11. Thunderstorms (Giông bão)
- Pack `nature_thunder_storm` (premium, 12 recordings); art slot `pack.nature-thunder-storm`; path `assets/art/pack_nature_thunder_storm.webp`, master `content/artwork_sources/pack_nature_thunder_storm.png`, 1600x900.
- Shows: one night-sky scene: a distant storm front over the ridge, one soft flash inside the clouds, rain sheets.

### 12. Ocean and Water (Biển và dòng nước)
- Pack `nature_ocean_water` (premium, 18 recordings); art slot `pack.nature-ocean-water`; path `assets/art/pack_nature_ocean_water.webp`, master `content/artwork_sources/pack_nature_ocean_water.png`, 1600x900.
- Shows: one night-sky scene: a moonlit shoreline with slow waves folding onto dark sand and a stream meeting the sea.

### 13. Forest and Jungle I (Rừng xanh I)
- Pack `nature_forest_jungle_1` (premium, 10 recordings); art slot `pack.nature-forest-jungle-1`; path `assets/art/pack_nature_forest_jungle_1.webp`, master `content/artwork_sources/pack_nature_forest_jungle_1.png`, 1600x900.
- Shows: one night-sky scene: tall forest at night, moonlight through layered canopy, a narrow path.

### 14. Forest and Jungle II (Rừng xanh II)
- Pack `nature_forest_jungle_2` (premium, 11 recordings); art slot `pack.nature-forest-jungle-2`; path `assets/art/pack_nature_forest_jungle_2.webp`, master `content/artwork_sources/pack_nature_forest_jungle_2.png`, 1600x900.
- Shows: one night-sky scene: tall forest at night, moonlight through layered canopy, a narrow path.

### 15. Birds and Wildlife (Chim và muông thú)
- Pack `nature_birds_animals` (premium, 41 recordings); art slot `pack.nature-birds-animals`; path `assets/art/pack_nature_birds_animals.webp`, master `content/artwork_sources/pack_nature_birds_animals.png`, 1600x900.
- Shows: one night-sky scene: a quiet marsh at dusk turning to night, reeds and a heron silhouette far away.

### 16. Wind and Weather (Gió và thời tiết)
- Pack `nature_wind_weather` (premium, 16 recordings); art slot `pack.nature-wind-weather`; path `assets/art/pack_nature_wind_weather.webp`, master `content/artwork_sources/pack_nature_wind_weather.png`, 1600x900.
- Shows: one night-sky scene: mist and wind crossing an open field, grasses bent under a pale moon.

### 17. Seasons of the Earth (Bốn mùa đất trời)
- Pack `nature_earth_seasons` (premium, 8 recordings); art slot `pack.nature-earth-seasons`; path `assets/art/pack_nature_earth_seasons.webp`, master `content/artwork_sources/pack_nature_earth_seasons.png`, 1600x900.
- Shows: one night-sky scene: four small seasonal trees on a hill under one night sky, snow to blossom.

### 18. Fireplace (Lò sưởi)
- Pack `cozy_fireplace` (premium, 12 recordings); art slot `pack.cozy-fireplace`; path `assets/art/pack_cozy_fireplace.webp`, master `content/artwork_sources/pack_cozy_fireplace.png`, 1600x900.
- Shows: one night-sky scene: a stone hearth glowing in a dark room, the only warm light in the frame.

### 19. Café (Quán cà phê)
- Pack `cozy_cafe` (premium, 9 recordings); art slot `pack.cozy-cafe`; path `assets/art/pack_cozy_cafe.webp`, master `content/artwork_sources/pack_cozy_cafe.png`, 1600x900.
- Shows: one night-sky scene: a small café window at night, warm light, empty cups on the sill, rain outside.

### 20. Library and Study (Thư viện và góc học)
- Pack `cozy_library` (premium, 7 recordings); art slot `pack.cozy-library`; path `assets/art/pack_cozy_library.webp`, master `content/artwork_sources/pack_cozy_library.png`, 1600x900.
- Shows: one night-sky scene: tall bookshelves under a reading lamp, a moonlit arched window.

### 21. Home Comforts (Góc nhà ấm áp)
- Pack `cozy_home` (premium, 18 recordings); art slot `pack.cozy-home`; path `assets/art/pack_cozy_home.webp`, master `content/artwork_sources/pack_cozy_home.png`, 1600x900.
- Shows: one night-sky scene: a sleeping house with one lit window, a clock and a kettle seen through the glass.

### 22. Journeys (Trên đường đi)
- Pack `cozy_transportation` (premium, 13 recordings); art slot `pack.cozy-transportation`; path `assets/art/pack_cozy_transportation.webp`, master `content/artwork_sources/pack_cozy_transportation.png`, 1600x900.
- Shows: one night-sky scene: a night train crossing a viaduct, lit carriages small against the stars.

### 23. City at Night (Phố đêm)
- Pack `cozy_city_night` (premium, 12 recordings); art slot `pack.cozy-city-night`; path `assets/art/pack_cozy_city_night.webp`, master `content/artwork_sources/pack_cozy_city_night.png`, 1600x900.
- Shows: one night-sky scene: rooftops of a quiet city at night, a few lit windows, wet streets.

### 24. Fans and Machines (Quạt và máy móc)
- Pack `cozy_machines_fans` (premium, 12 recordings); art slot `pack.cozy-machines-fans`; path `assets/art/pack_cozy_machines_fans.webp`, master `content/artwork_sources/pack_cozy_machines_fans.png`, 1600x900.
- Shows: one night-sky scene: a slowly turning fan in a dim room, moonlight through blinds.

### 25. Medieval Worlds I (Thế giới trung cổ I)
- Pack `worlds_medieval_1` (premium, 71 recordings); art slot `pack.worlds-medieval-1`; path `assets/art/pack_worlds_medieval_1.webp`, master `content/artwork_sources/pack_worlds_medieval_1.png`, 1600x900.
- Shows: one night-sky scene: a stone village and keep under the moon, lanterns in the square.

### 26. Medieval Worlds II (Thế giới trung cổ II)
- Pack `worlds_medieval_2` (premium, 78 recordings); art slot `pack.worlds-medieval-2`; path `assets/art/pack_worlds_medieval_2.webp`, master `content/artwork_sources/pack_worlds_medieval_2.png`, 1600x900.
- Shows: one night-sky scene: a stone village and keep under the moon, lanterns in the square.

### 27. High Fantasy (Kỳ ảo huyền thoại)
- Pack `worlds_high_fantasy` (premium, 118 recordings); art slot `pack.worlds-high-fantasy`; path `assets/art/pack_worlds_high_fantasy.webp`, master `content/artwork_sources/pack_worlds_high_fantasy.png`, 1600x900.
- Shows: one night-sky scene: floating islands with waterfalls under a starry sky, a distant glowing tower.

### 28. Dark Fantasy (Kỳ ảo u tối)
- Pack `worlds_dark_fantasy` (premium, 21 recordings); art slot `pack.worlds-dark-fantasy`; path `assets/art/pack_worlds_dark_fantasy.webp`, master `content/artwork_sources/pack_worlds_dark_fantasy.png`, 1600x900.
- Shows: one night-sky scene: a misty swamp and a dead tree under a red-tinged moon, dim lantern.

### 29. Mythology (Thần thoại)
- Pack `worlds_mythology` (premium, 10 recordings); art slot `pack.worlds-mythology`; path `assets/art/pack_worlds_mythology.webp`, master `content/artwork_sources/pack_worlds_mythology.png`, 1600x900.
- Shows: one night-sky scene: ancient temple columns on a cliff under a vast starfield.

### 30. Science Fiction (Khoa học viễn tưởng)
- Pack `worlds_science_fiction` (premium, 61 recordings); art slot `pack.worlds-science-fiction`; path `assets/art/pack_worlds_science_fiction.webp`, master `content/artwork_sources/pack_worlds_science_fiction.png`, 1600x900.
- Shows: one night-sky scene: a spacecraft observation window looking at a ringed planet.

### 31. Cyberpunk (Cyberpunk)
- Pack `worlds_cyberpunk` (premium, 17 recordings); art slot `pack.worlds-cyberpunk`; path `assets/art/pack_worlds_cyberpunk.webp`, master `content/artwork_sources/pack_worlds_cyberpunk.png`, 1600x900.
- Shows: one night-sky scene: a rain-wet neon alley seen from above, soft signs without letters.

### 32. White Noise (Tiếng ồn trắng)
- Pack `noise_white` (premium, 11 recordings); art slot `pack.noise-white`; path `assets/art/pack_noise_white.webp`, master `content/artwork_sources/pack_noise_white.png`, 1600x900.
- Shows: one night-sky scene: an even starfield fading into a bright soft haze.

### 33. Pink Noise (Tiếng ồn hồng)
- Pack `noise_pink` (premium, 7 recordings); art slot `pack.noise-pink`; path `assets/art/pack_noise_pink.webp`, master `content/artwork_sources/pack_noise_pink.png`, 1600x900.
- Shows: one night-sky scene: a pink-tinted dusk sky over still water, very even and calm.

### 34. Brown Noise (Tiếng ồn nâu)
- Pack `noise_brown` (premium, 9 recordings); art slot `pack.noise-brown`; path `assets/art/pack_noise_brown.webp`, master `content/artwork_sources/pack_noise_brown.png`, 1600x900.
- Shows: one night-sky scene: a deep brown-violet night over warm low hills, very soft.

### 35. Green Noise (Tiếng ồn xanh lá)
- Pack `noise_green_style` (premium, 8 recordings); art slot `pack.noise-green-style`; path `assets/art/pack_noise_green_style.webp`, master `content/artwork_sources/pack_noise_green_style.png`, 1600x900.
- Shows: one night-sky scene: a green aurora rippling slowly over a dark lake.

### 36. Blue and Violet Noise I (Tiếng ồn xanh lam và tím I)
- Pack `noise_blue_violet_1` (premium, 2 recordings); art slot `pack.noise-blue-violet-1`; path `assets/art/pack_noise_blue_violet_1.webp`, master `content/artwork_sources/pack_noise_blue_violet_1.png`, 1600x900.
- Shows: one night-sky scene: a blue-violet nebula in a clear night sky.

### 37. Blue and Violet Noise II (Tiếng ồn xanh lam và tím II)
- Pack `noise_blue_violet_2` (premium, 4 recordings); art slot `pack.noise-blue-violet-2`; path `assets/art/pack_noise_blue_violet_2.webp`, master `content/artwork_sources/pack_noise_blue_violet_2.png`, 1600x900.
- Shows: one night-sky scene: a blue-violet nebula in a clear night sky.

### 38. Binaural and Isochronic Tones (Nhịp binaural và âm isochronic)
- Pack `noise_binaural_isochronic` (premium, 10 recordings); art slot `pack.noise-binaural-isochronic`; path `assets/art/pack_noise_binaural_isochronic.webp`, master `content/artwork_sources/pack_noise_binaural_isochronic.png`, 1600x900.
- Shows: one night-sky scene: two moons mirrored in still water, perfectly balanced. Quiet secondary hints, never a collage: a lighthouse beam pulsing gently across a calm night sea.

### 39. Ambient Frequencies (Tần số nền)
- Pack `noise_ambient_frequency` (premium, 19 recordings); art slot `pack.noise-ambient-frequency`; path `assets/art/pack_noise_ambient_frequency.webp`, master `content/artwork_sources/pack_noise_ambient_frequency.png`, 1600x900.
- Shows: one night-sky scene: slow concentric ripples of light on a dark pond under stars.

### 40. ASMR and Textures (ASMR và chất liệu âm thanh)
- Pack `asmr_textures` (premium, 87 recordings); art slot `pack.asmr-textures`; path `assets/art/pack_asmr_textures.webp`, master `content/artwork_sources/pack_asmr_textures.png`, 1600x900.
- Shows: one night-sky scene: raindrops tapping on a wooden windowsill, close and quiet. Quiet secondary hints, never a collage: a soft brush resting on paper by moonlight; a pencil and textured paper on a desk under a lamp.

### 41. Ambient and Zen (Ambient và thiền định)
- Pack `music_ambient_zen` (premium, 10 recordings); art slot `pack.music-ambient-zen`; path `assets/art/pack_music_ambient_zen.webp`, master `content/artwork_sources/pack_music_ambient_zen.png`, 1600x900.
- Shows: one night-sky scene: a calm horizon of layered clouds lit by moonlight. Quiet secondary hints, never a collage: a raked stone garden with one stone and a pale moon.

### 42. Lo-fi I (Lo-fi I)
- Pack `music_lo_fi_1` (premium, 14 recordings); art slot `pack.music-lo-fi-1`; path `assets/art/pack_music_lo_fi_1.webp`, master `content/artwork_sources/pack_music_lo_fi_1.png`, 1600x900.
- Shows: one night-sky scene: a desk by a window at night, a small lamp, rain on the glass.

### 43. Lo-fi II (Lo-fi II)
- Pack `music_lo_fi_2` (premium, 15 recordings); art slot `pack.music-lo-fi-2`; path `assets/art/pack_music_lo_fi_2.webp`, master `content/artwork_sources/pack_music_lo_fi_2.png`, 1600x900.
- Shows: one night-sky scene: a desk by a window at night, a small lamp, rain on the glass.

### 44. Lo-fi III (Lo-fi III)
- Pack `music_lo_fi_3` (premium, 15 recordings); art slot `pack.music-lo-fi-3`; path `assets/art/pack_music_lo_fi_3.webp`, master `content/artwork_sources/pack_music_lo_fi_3.png`, 1600x900.
- Shows: one night-sky scene: a desk by a window at night, a small lamp, rain on the glass.

### 45. Cinematic Ambient and Soft Piano (Nhạc nền điện ảnh và piano nhẹ)
- Pack `music_cinematic_ambient_soft_piano` (premium, 11 recordings); art slot `pack.music-cinematic-ambient-soft-piano`; path `assets/art/pack_music_cinematic_ambient_soft_piano.webp`, master `content/artwork_sources/pack_music_cinematic_ambient_soft_piano.png`, 1600x900.
- Shows: one night-sky scene: a vast valley at night with a winding river reflecting the moon. Quiet secondary hints, never a collage: an upright piano under a moonlit window, the lid open.

### 46. Medieval and Celtic (Trung cổ và Celtic)
- Pack `music_medieval_celtic` (premium, 14 recordings); art slot `pack.music-medieval-celtic`; path `assets/art/pack_music_medieval_celtic.webp`, master `content/artwork_sources/pack_music_medieval_celtic.png`, 1600x900.
- Shows: one night-sky scene: standing stones on a green hill under the moon.

### 47. Fantasy RPG (Nhạc game kỳ ảo)
- Pack `music_fantasy_rpg` (premium, 15 recordings); art slot `pack.music-fantasy-rpg`; path `assets/art/pack_music_fantasy_rpg.webp`, master `content/artwork_sources/pack_music_fantasy_rpg.png`, 1600x900.
- Shows: one night-sky scene: a lantern-lit tavern sign and a road leading toward mountains.

### 48. Space and Dreamscapes (Vũ trụ và miền mơ)
- Pack `music_space_dreamscape` (premium, 17 recordings); art slot `pack.music-space-dreamscape`; path `assets/art/pack_music_space_dreamscape.webp`, master `content/artwork_sources/pack_music_space_dreamscape.png`, 1600x900.
- Shows: one night-sky scene: a slowly turning galaxy over a dark planet horizon. Quiet secondary hints, never a collage: clouds drifting over a moonlit sea, soft and dreamlike.

### 49. Synthwave (Synthwave)
- Pack `music_synthwave` (premium, 9 recordings); art slot `pack.music-synthwave`; path `assets/art/pack_music_synthwave.webp`, master `content/artwork_sources/pack_music_synthwave.png`, 1600x900.
- Shows: one night-sky scene: a soft gradient sunset grid fading into stars, low-saturation.

### 50. Acoustic and Jazz (Acoustic và jazz)
- Pack `music_acoustic_jazz` (premium, 12 recordings); art slot `pack.music-acoustic-jazz`; path `assets/art/pack_music_acoustic_jazz.webp`, master `content/artwork_sources/pack_music_acoustic_jazz.png`, 1600x900.
- Shows: one night-sky scene: a guitar and a lamp in a corner of a small room at night.

## Count

50 covers, one per pack.
