# UX redesign contract

Decision record, 28 November 2026. This contract governs the rebuilt Flutter UI in `lib/`. The audio engine, DSP, content delivery, billing and entitlement logic, catalog data and media assets are unchanged; the UI wires their existing APIs. Process: `design-taste-frontend` (app-screen run, `true-black-flat` style dealt with the brand palette and type kept, seed 833309132) and `frontend-ui-engineering`.

## 1. Inventory

**Objects and magnitudes**

| Object | Fields and units | Real size |
|---|---|---|
| Listening entry | world mix, Aria (track), Rainfall alone, Field wind alone; title, subtitle, artwork crop, accent | 4 bundled, plus downloaded previews |
| Mix | three layer gains 0–100 %, mute, solo, master 0–100 %, perspective (under shelter / open air), rain recording (6) | 1 live mix |
| Saved mix | name (1–64 chars), levels, rain recording, perspective | 0–40 |
| Favourite | world or one layer entry | 0–4 |
| Sleep timer | 1–720 min, countdown m:ss, 20 s fade | 0–1 |
| Ritual | Focus (work 1–120, break 1–60, long break 1–60 min, activity tag, distractions), Breathe (gentle 4–6 or box 4–4–4–4, 1–30 min), Journey (1–60 min, 3 stages that drive the mix) | 1 running at a time; history ≤ 40 |
| Pack | title, size MB, recordings (title, credit, licence), store state (missing, queued, waiting, paused, confirm, downloading %, installing, ready, update, failed, cancelled, unavailable), subscription product | store catalog |
| Device settings | language (device, en, vi), Drive sync (unsupported, off, working, ready, failed; account, last sync) | 1 |

**People and jobs.** One listener, mostly on a phone at night (sleep) or at a desk (focus, long sessions). Jobs by frequency: resume listening (several times a day), set or cancel the sleep timer, change how the world sounds (layer levels, rain recording, perspective), start a focus/breathe/journey ritual, recall or save a mix, find something to play, manage downloads and the subscription, share a mix code, change language, connect Drive. The most frequent job, play/pause, is one tap from every screen.

**The product's own things.** The Rain Observatory artwork (copper dome, lit window), the Aria artwork, the three-strand mark, Baskervville titles over DM Sans, rain/air/score layer colours, the six rain recordings by name.

## 2. Flow

The player is the persistent object; everything else is a place to find or plan listening.

- **The stage** (expanded player, `/#/listen`). The app opens here. Question: *What am I hearing, and how does it sound?* Biggest: the artwork with the entry's name and the play control. Below it (phone) or beside it (≥ 900 px): the mixer, the other entries, mix actions.
- **Library** (`/#/library`). Question: *What can I play, and what have I kept?* Search with the type filters (all, music, soundscapes, layers, favourites), the collection, saved mixes (load, remove), last played, Downloads & storage.
- **Rituals** (`/#/rituals`). Question: *Which practice do I start, and how much is left?* Focus, Breathe and Journey share one screen: setup becomes the running view in place; the plan is drawn as a timeline the session moves along.
- **Settings** (`/#/settings`). Question: *How is Sonvella set up on this device?* Language, Backup & sync (Drive), Downloads & subscription, About (privacy, terms, credits, licences).
- **Downloads & storage** (pushed page). Question: *What is on this device, and what can I add?* Packs with state, progress, recordings and actions; subscription and restore purchases in the page, not only as icons.
- **Sheets**: sleep timer, save mix, mix code, delete confirmations. Dialogs keep their existing confirmations (download size, store offer).

Collapsing the stage (drag down, chevron, back, Esc) reveals the last section; the player stays docked as a bar above the navigation and expands again with a tap or an upward drag. Old Home, Explore and Studio are folded: Home's featured release and Studio's mixer are the stage, Explore's search is in Library.

## 3. States

| State | Treatment |
|---|---|
| Empty | Saved mixes: one sentence and "Open the mixer". Favourites filter: one sentence. Search: "No matching sounds." with clear. Focus history hidden until a session exists. |
| Loading | Play control shows a small spinner in place with the label "Preparing audio…"; controls that need the transport disable without moving. Rituals show the final layout once strings load. Packs keep their last state while the store bridge polls. |
| Error | In place, one sentence and a retry: audio start (`playError`) on the stage and in the bar, rain switch, save/restore errors, pack and store errors as a live message at the top of Downloads, Drive failures in the sync tile. |
| Offline | The bundled collection always plays. Downloads shows "Waiting for Wi-Fi" per pack; Drive sync reports offline and keeps local data. Listening never needs an account. |
| Purchase pending | Store message "The store is waiting for payment confirmation." stays at the top of Downloads; pack actions stay available; restore is a visible button. |
| Unsupported | No content provider: the Downloads row explains it is unavailable on this device. Drive sync unsupported: the tile says so and shows no action. |

## 4. Responsive rules (320–1440)

- **< 600 (phone)**: bottom navigation of three labelled destinations under a 64 px player bar; stage is one column, artwork 4:5 up to 46 % of the height; 16 px margins; 48 px touch targets.
- **600–1023 (tablet)**: labelled navigation rail on the left; player bar spans the content; stage stays one column with a wider artwork (16:10).
- **≥ 1024 (desktop)**: 232 px sidebar on the page ground (mark, destinations, Drive status); a 76 px player bar across the content's foot; the stage is two columns: the artwork with title and transport (flexible) beside a 400 px mixer column. Library puts saved mixes and downloads in a 384 px right column.
- Text scales to 200 %: rows wrap, the stage switches to one column when scaled type would crowd the two columns.

## 5. Platform behaviour

| Platform | Behaviour |
|---|---|
| Android | System and predictive back: close sheet, then collapse the stage, then return to Library, then leave. Media notification and lock screen controls keep working through `media_transport.dart`. |
| iOS | Swipe down on the stage collapses it; Cupertino page transition for pushed pages and swipe-back; safe areas respected. |
| macOS, Windows | Sidebar layout; shortcuts: Space play/pause, Esc collapse or leave immersive view, Ctrl/Cmd+1–3 sections, Ctrl/Cmd+L open the stage, F immersive view; hover states on rows and controls. |
| Web | Hash URLs `#/listen`, `#/library`, `#/rituals`, `#/settings`; browser back and forward move between them through the Router; same shortcuts as desktop. |

## 6. Signature

**Element: the three strands.** The brand mark's three lines become the mixer. Each layer (rain, air, score) is a strand in its own colour whose wave height is its level; the strand is the slider. While audio plays the strands drift slowly; when a Journey ramps the mix they ease to the new levels.

**Motion: the window opens.** The artwork in the player bar grows into the stage in one continuous move: its corners relax from 8 to 20 px while it travels and scales, the panel follows the finger during a drag, and a critically damped spring settles it (no overshoot). Controls fade in after the artwork has covered half the distance. Reverse on collapse. Reduced motion: the stage switches without travel and the strands stop drifting.

## 7. Smoothness rules

- Session-driven rebuilds are scoped by `SessionSelect`, which rebuilds a widget only when its selected value changes; the per-second sleep countdown rebuilds one label.
- Strands, atmosphere and the breathing orb paint from animation controllers inside `RepaintBoundary`; no widget rebuilds per frame; level changes during a drag write to the engine once per event, exactly as before.
- The stage art is precached; covers decode at their display size (`cacheWidth`).
- Tickers stop when the stage is collapsed, during the open/close travel, when the app is backgrounded, when audio is paused and when reduced motion is on.
- Transitions use transform and opacity; the panel is laid out once at full size and translated.

## 8. Patterns rejected

A five-tab bottom bar copied from the old app; Home, Explore and Studio as separate tabs for four entries; a hero banner duplicating the player; accent-filled buttons, tabs or nav (the primary control is an inverted paper pill); tracked uppercase eyebrows; icons in tinted squares on layer rows; gradients other than the measured scrim over artwork; shadows on resting cards; borders on cards (elevation by lightness); rain or particles as fake audio meters; a full-screen spinner; toasts for errors that belong to a block; icon-only actions for restore purchases or subscription.
