# Design system

The listening home leads with a playable Aria release and a separate Soundscapes shelf. A persistent mini-player identifies the selected recording or mix. Artwork opens the full player, which presents elapsed time, seek, restart, sleep timer and master volume. A recording can play on its own and return to the mixer while preserving the user's faders. Explore groups music, soundscapes and field recordings. Library saves favorites by listening entry and remembers the last selection.

Rain Observatory establishes the visual language. A warmly lit shelter sits inside a much larger landscape. The copper dome and mountain silhouette remain readable when cropped. Keep the scene's illuminated window in frame on narrow displays and reserve the quietest image area for text. Main type and interactive controls sit against a solid field or a measured scrim.

| Token | First collection | Use |
|---|---|---|
| Background / surface | `#101014` / `#1B1A20` | Shell and control panels |
| Primary / secondary text | `#FAF3EC` / `#C4BBC6` | Main reading and supporting detail |
| Interactive accent | `#F7C89E` piano, `#BFD7CE` soundscape | Transport, slider thumbs and selection |
| Divider | `#3D3541` | Structural separation |
| Display / controls | Baskervville / DM Sans | Locally bundled, with OFL notices |
| Layer colors | Blue rain, sage air, warm ochre score | Always pair with a text label or semantic name |

Runtime tokens and environmental rendering live in `lib/design.dart`. Compact navigation and wide navigation share transport and mix state. Favor generous controls and sparse shelves over repeated tiles. Keep the core interfaces keyboard-operable, localize text and allow wrapping at large type sizes. Check overlays against the actual artwork at the device crop.

The geometric launcher mark depicts a dome, a copper star and a mountain-shaped sound pulse. Original sources and generation prompts are indexed in `assets/registry/art.json`. The scene master and compressed app image are in `content/artwork_sources/` and `assets/art/`. Regenerate renditions with `py tools/project/visuals.py` (Pillow). Preserve approved metadata when binaries are unchanged. Light/OLED families, foldables, further art collections and complete token/contrast audits remain open.

The piano artwork has its own master, cropped views and exact generation prompt. [Aria artwork registry](../assets/registry/track_art.json) · [Artwork provenance](../content/provenance/aria-art.md)
