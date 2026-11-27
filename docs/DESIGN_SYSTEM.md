# Design system

The app opens on the stage: the artwork, what is playing, one paper play pill, and the mixer drawn as three strands (rain, wind, piano) plus master, rain recording and perspective. Collapsed, the stage is a bar above Library (search, collection, saved mixes, downloads), Rituals and Settings (language, Drive backup, downloads, about). A recording can play on its own and return to the mix while preserving the user's faders. The contract, states and platform behaviour are in [UX_REDESIGN.md](UX_REDESIGN.md).

Style: true-black flat with the brand palette. Elevation by lightness alone (`background`, `surface`, `raised`), no borders or shadows on cards, the primary control inverted (paper fill, ground text), colour only on data (layer strands, progress, plan bars), navigation marked by brightness on a neutral pill.

Rain Observatory establishes the visual language. A warmly lit shelter sits inside a much larger landscape. The copper dome and mountain silhouette remain readable when cropped. Keep the scene's illuminated window in frame on narrow displays and reserve the quietest image area for text. Main type and interactive controls sit against a solid field or a measured scrim.

| Token | First collection | Use |
|---|---|---|
| Background / surface | `#101014` / `#1B1A20` | Shell and control panels |
| Primary / secondary text | `#FAF3EC` / `#C4BBC6` | Main reading and supporting detail |
| Interactive accent | `#F7C89E` piano, `#BFD7CE` soundscape | Transport, slider thumbs and selection |
| Raised / faint text | `#27252D` / `#A39AA6` | Nested panels, chips; meta text at 4.5:1 or better |
| Divider | `#3D3541` | Structural separation |
| Display / controls | Baskervville / DM Sans | Locally bundled, with OFL notices |
| Layer colors | Blue rain, sage air, warm ochre score | Always pair with a text label or semantic name |

Runtime tokens and environmental rendering live in `lib/design.dart`. Compact navigation and wide navigation share transport and mix state. Favor generous controls and sparse shelves over repeated tiles. Keep the core interfaces keyboard-operable, localize text and allow wrapping at large type sizes. Check overlays against the actual artwork at the device crop.

The geometric launcher mark depicts a dome, a copper star and a mountain-shaped sound pulse. Original sources and generation prompts are indexed in `assets/registry/art.json`. The scene master and compressed app image are in `content/artwork_sources/` and `assets/art/`. Regenerate renditions with `py tools/project/visuals.py` (Pillow). Preserve approved metadata when binaries are unchanged. Light/OLED families, foldables, further art collections and complete token/contrast audits remain open.

The piano artwork has its own master, cropped views and exact generation prompt. [Aria artwork registry](../assets/registry/track_art.json) · [Artwork provenance](../content/provenance/aria-art.md)
