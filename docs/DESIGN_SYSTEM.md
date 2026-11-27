# Design system

The app opens on the stage: a night sky with the artwork as a round moon, what is playing, one paper play pill, and the mixer (rain, wind, piano) plus master, rain recording and perspective. The moon's halo breathes at sleep pace while sound plays and follows the mix; the sky's stars, rain and wind lines follow the three levels. Collapsed, the stage is a bar above Library (search, collection, saved mixes, downloads), Rituals and Settings (language, Drive backup, downloads, about). A recording can play on its own and return to the mix while preserving the user's faders. The contract, the three mixer variants under review, states and platform behaviour are in [UX_REDESIGN.md](UX_REDESIGN.md) §6.

Style: "Night sky, deep" (owner choice, 28 November 2026) on the true-black-flat model. Elevation by lightness alone (`background`, `surface`, `raised`), no borders or shadows on cards, the primary control inverted (paper fill, ground text), colour only on data (layer hues on strands, knobs, readouts and stars; progress; plan bars), navigation marked by brightness on a neutral pill. The only glow is the moon's halo.

| Token | Value | Use |
|---|---|---|
| Background / surface / raised | `#07080E` / `#10121A` / `#1C1F2B` | Sky ground, panels, nested controls |
| Primary / secondary / meta text | `#F4EFE6` / `#BEBACB` / `#A09CB0` | Moonlight ink; supporting detail; meta (6.1:1 on raised or better) |
| Accent | `#F2D3A0` moonlight, `#B9D8CB` starlight | Halo warmth, selection |
| Layer colours | rain `#9CC4EA`, wind `#A6D8C0`, piano `#F0C78E` | Always paired with a text label |
| Divider | `#2E3242` | Structural separation |
| Display / controls | Spectral (300, 400) / Be Vietnam Pro (400, 500, 600) | Static TTFs in git with OFL notices; full Vietnamese checked by `test/font_coverage_test.dart` |

Runtime tokens and environmental rendering live in `lib/design.dart`. Compact navigation and wide navigation share transport and mix state. Favor generous controls and sparse shelves over repeated tiles. Keep the core interfaces keyboard-operable, localize text and allow wrapping at large type sizes. Check overlays against the actual artwork at the device crop.

The geometric launcher mark depicts a dome, a copper star and a mountain-shaped sound pulse. Original sources and generation prompts are indexed in `assets/registry/art.json`. The scene master and compressed app image are in `content/artwork_sources/` and `assets/art/`. Regenerate renditions with `py tools/project/visuals.py` (Pillow). Preserve approved metadata when binaries are unchanged. Light/OLED families, foldables, further art collections and complete token/contrast audits remain open.

The piano artwork has its own master, cropped views and exact generation prompt. [Aria artwork registry](../assets/registry/track_art.json) · [Artwork provenance](../content/provenance/aria-art.md)
