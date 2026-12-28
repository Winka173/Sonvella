# UX redesign contract

Decision record, 28 November 2026. This contract governs the rebuilt Flutter UI in `lib/`. The audio engine, DSP, content delivery, billing and entitlement logic, catalog data and media assets are unchanged; the UI wires their existing APIs. Process: `design-taste-frontend` (app-screen run, `true-black-flat` style dealt with the brand palette and type kept, seed 833309132) and `frontend-ui-engineering`.

## 1. Inventory

**Objects and magnitudes**

| Object | Fields and units | Real size |
|---|---|---|
| Listening entry | world mix, Aria (track), Rainfall alone, Field wind alone; title, subtitle, artwork crop, accent | 4 bundled, plus downloaded recordings played alone |
| Mix | three layer gains 0–100 %, mute, master 0–100 %, perspective (under shelter / open air), rain recording (6), downloaded layers (catalog id and level 0–100 %; each one ready, needs a download, needs Premium or unavailable here) | 1 live mix; 0–4 downloaded layers |
| Saved mix | name (1–64 chars), levels, rain recording, perspective, downloaded layers (ids and levels) | 0–40 |
| Favourite | world or one layer entry; a downloaded recording by catalog id | 0–4 bundled; 0–500 downloaded |
| Sleep timer | 1–720 min, countdown m:ss, 20 s fade | 0–1 |
| Ritual | Focus (work 1–120, break 1–60, long break 1–60 min, activity tag), Breathe (gentle 4–6 or box 4–4–4–4, 1–30 min), Journey (1–60 min, 3 stages that drive the mix) | 1 running at a time; history ≤ 40 |
| Pack | title, size MB, recordings (title, credit, licence), store state (missing, queued, waiting, paused, confirm, downloading %, installing, ready, update, failed, cancelled, unavailable), subscription product | store catalog |
| Device settings | language (device, en, vi), Drive sync (unsupported, off, working, ready, failed; account, last sync) | 1 |

**People and jobs.** One listener, mostly on a phone at night (sleep) or at a desk (focus, long sessions). Jobs by frequency: resume listening (several times a day), set or cancel the sleep timer, change how the world sounds (layer levels, rain recording, perspective), start a focus/breathe/journey ritual, recall or save a mix, find something to play, manage downloads and the subscription, share a mix code, change language, connect Drive. The most frequent job, play/pause, is one tap from every screen.

**The product's own things.** The Rain Observatory artwork (copper dome, lit window), the Aria artwork, the three-strand mark, Spectral titles over Be Vietnam Pro, rain/air/score layer colours, the six rain recordings by name.

## 2. Flow

The player is the persistent object; everything else is a place to find or plan listening.

- **The stage** (expanded player, `/#/listen`). The app opens here. Question: *What am I hearing, and how does it sound?* Biggest: the artwork with the entry's name and the play control. Below it (phone) or beside it (≥ 900 px): the mixer, the other entries, mix actions.
- **Library** (`/#/library`). Question: *What can I play, and what have I kept?* Search with the type filters (all, music, soundscapes, layers, favourites), the collection, saved mixes (load, remove), last played, Downloads & storage. Search and Favourites list downloaded recordings too: a downloaded one plays alone from its row (and opens the stage), the others open their collection in Downloads. On the stage, a recording playing alone offers "Add to mix"; the mixer lists downloaded layers as strands in a fourth hue with Remove (and Get when it needs a download or Premium), and "Add a downloaded recording" opens a searchable list of installed recordings, favourites first.
- **Rituals** (`/#/rituals`). Question: *Which practice do I start, and how much is left?* Focus, Breathe and Journey share one screen: setup becomes the running view in place; the plan is drawn as a timeline the session moves along.
- **Settings** (`/#/settings`). Question: *How is Sonvella set up on this device?* Language, Backup & sync (Drive), Downloads & subscription, About (privacy, terms, credits, licences).
- **Downloads & storage** (pushed page). Question: *What is on this device, and what can I add?* Packs with state, progress, recordings and actions; subscription and restore purchases in the page by name (restore and check for new collections are named items of the header's ⋯ menu since 29 November 2026), never icon-only.
- **Pushed pages** (Downloads, Sound credits, Privacy, Terms) cover the screen on a phone; on a tablet or desktop they open beside the rail or sidebar and above the player bar, with back, Esc and choosing a section closing them. Their header (back, title, menu) sits on the page's centred column.
- **Sheets**: sleep timer, save mix, delete confirmations. Dialogs keep their existing confirmations (download size, store offer).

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
- **600–1023 (tablet)**: labelled navigation rail on the left; player bar spans the content; stage stays one column with a wider artwork (16:10). From 720 px of content (an 840 px tablet), Library and Settings use two columns (312 px kept column, 240 px labels) so a tablet is not a stretched phone.
- **≥ 1024 (desktop)**: 232 px sidebar on the page ground (mark, destinations, Drive status); a 76 px player bar across the content's foot; the stage is two columns: the artwork with title and transport (flexible) beside a 400 px mixer column. Library puts saved mixes and downloads in a 384 px right column.
- Text scales to 200 %: rows wrap, the stage switches to one column when scaled type would crowd the two columns.

## 5. Platform behaviour

| Platform | Behaviour |
|---|---|
| Android | System and predictive back: close sheet, then collapse the stage, then return to Library, then leave. Media notification and lock screen controls keep working through `media_transport.dart`. |
| iOS | Swipe down on the stage collapses it; Cupertino page transition for pushed pages and swipe-back; safe areas respected. |
| macOS, Windows | Sidebar layout; shortcuts: Space play/pause, Esc collapse or leave immersive view, Ctrl/Cmd+1–3 sections, Ctrl/Cmd+L open the stage, F immersive view; hover states on rows and controls. |
| Web | Hash URLs `#/listen`, `#/library`, `#/rituals`, `#/settings`; browser back and forward move between them through the Router; same shortcuts as desktop. |

## 6. Night sky (28 November 2026)

The owner chose the mood **"Night sky, deep"** for listening before sleep and asked for a more creative stage, Vietnamese that renders without missing glyphs, and three mixer variants to compare. Process: `design-taste-frontend` app run again (`true-black-flat` dealt, seed 937262893; face: a cool near-black night ground in place of `#000`, the layer hues as the only data colour) and `frontend-ui-engineering` (this contract before code).

**Type.** Be Vietnam Pro (UI: 400, 500, 600) and Spectral (display: 300 for titles, 400 under 24 px). Both are static TTFs from google/fonts with the `vietnamese` subset; every precomposed Vietnamese letter is checked by `test/font_coverage_test.dart` against the files' `cmap`, together with every character in `assets/l10n/*.json`. Be Vietnam Pro was drawn for Vietnamese, so its stacked marks (ẳ ẵ ặ ỡ ợ ữ ự) sit inside the line height; Spectral is a screen-first literary serif whose light weight reads like a title on a night page without shouting. DM Sans and Baskervville are retired: both lacked Vietnamese letters (boxes in "mưa", "Bản phối").

**Ground and light.** Ground `#07080E` (a cool near-black, not navy), surface `#10121A`, raised `#1C1F2B`, moonlight text `#F4EFE6`; secondary `#BEBACB`, meta `#A09CB0` (≥ 4.5:1 on raised). Colour stays on data: rain `#9CC4EA`, wind `#A6D8C0`, piano `#F0C78E`. The one exception to "no glow" is the owner's: the halo around the moon.

**Signature: the moon breathes.** The artwork is a round moon set in the stage's sky. Its halo breathes at sleep pace (one breath in 8 s) while sound plays; its size and light follow the audible mix (levels × master, mute and solo respected) and its colour is the mix of the three layer hues by level. Thin rings leave the moon's edge like sound waves. The stars around it belong to the layers: a third of them each for rain, wind and piano, brighter as that layer rises. Rain streaks cross the sky in proportion to the rain level and wind lines drift low in proportion to wind. The same moon is the cover in the bar and in every row, and it flies between them ("the window opens" keeps its spring, now from circle to circle). Immersive view is the sky alone at full screen: the strongest moment of the app.

**Mixer variants** (one internal switch, `mixerVariant` in `lib/ui/mixer.dart`, set with `--dart-define=SONVELLA_MIXER=scene|dials|lines`; not a user option yet):

| Variant | Gesture | What stays visible | Fallback |
|---|---|---|---|
| A. Drag on the scene | On the sky: drag down for heavier rain, sideways for more wind; start on the moon and drag up for more piano. A floating readout names the layer and level while dragging; the sky answers at once. | Three level readouts under the title (tap one to fine-tune). | First-time hint over the sky (arrows and words, dismissed by "Got it" or the first drag, remembered on the device). Each readout is a screen-reader slider (increase / decrease by 5 %) and takes arrow keys; "Fine-tune levels" opens the plain sliders with mute, solo and master. |
| B. Dials | One round knob per sound like a desk: drag up or down to turn; the lit arc is the level in the layer's hue. Mute and solo are icon toggles under each knob; master is a thin line beneath. | All knobs. | Each knob is a screen-reader slider and takes arrow keys, Home and End. |
| C. Line sliders | The three moving strands, now with a star thumb on a dotted star-dust track. | All strands. | Real `Slider`s underneath. |

Every variant keeps reset, mute, master, rain recording, perspective and save mix.

**States added.** Hint shown / dismissed; dragging (readout visible); paused (halo rests dim and still, stars still); reduced motion (no breathing, rings or drift; levels still change the light at once).

**Responsive.** Phone: the sky is 44–46 % of the height with the moon at 62 % of the width (max 300 px), the title block centred under it and the favourite beside the play pill; in variant A the sky claims drags at once (the header still collapses the stage). ≥ 900 px content: the sky fills the left column with the moon at 38 % height and the details on the ground below it; the 400 px right column holds the variant's controls. 320 px: knobs shrink to fit three across (min 88 px), readouts wrap.

**Rejected for this pass.** A planet or galaxy illustration, constellation lines between stars, neon or gradients on controls, glow on anything but the moon, particles that pretend to meter audio (the stars follow levels, not samples), a mixer variant exposed to users before the owner chooses.

## 7. Smoothness rules

- Session-driven rebuilds are scoped by `SessionSelect`, which rebuilds a widget only when its selected value changes; the per-second sleep countdown rebuilds one label.
- The sky, strands, knobs, atmosphere and the breathing orb paint from animation controllers inside `RepaintBoundary`; levels reach the sky through a `ValueNotifier`, not a rebuild; no widget rebuilds per frame; level changes during a drag write to the engine once per event, exactly as before.
- The stage art is precached; covers decode at their display size (`cacheWidth`).
- Tickers stop when the stage is collapsed, during the open/close travel, when the app is backgrounded, when audio is paused and when reduced motion is on.
- Transitions use transform and opacity; the panel is laid out once at full size and translated.

## 8. Patterns rejected

A five-tab bottom bar copied from the old app; Home, Explore and Studio as separate tabs for four entries; a hero banner duplicating the player; accent-filled buttons, tabs or nav (the primary control is an inverted paper pill); tracked uppercase eyebrows; icons in tinted squares on layer rows; gradients other than the measured scrim over artwork; shadows on resting cards; borders on cards (elevation by lightness); rain or particles as fake audio meters; a full-screen spinner; toasts for errors that belong to a block; icon-only actions for restore purchases or subscription.

## 9. Scene pictures and three effects (28 November 2026)

The owner asked for a picture per recording, scene and ritual, and chose three effects. Process: `design-taste-frontend` app run (the stage keeps its `true-black-flat` face and the moon signature; inventory: six rain recordings, wind, piano, the world, three rituals, three journey stages, layer levels 0 to 1, a sleep timer of 5 to 90 minutes) and `frontend-ui-engineering` contract below.

**Job.** The stage answers "what am I hearing, and how long until it sleeps?". The moon carries both: its picture is the place the recording was made, its live layer is that recording at its level, and its phase is the time left.

**Primary action.** Unchanged: the paper pill (play or pause). The effects add no control and take no input (overlay, shade and dim ignore pointers).

**Pictures.** `ArtSlot` (`lib/scene/art.dart`) gives fifteen slots: the world, six rain recordings, wind, piano, three rituals and three journey stages; thirteen have their own planned file (`docs/ART_BRIEF.md` §F, registry `assets/registry/scene_art.json`). `ArtShelf` reads the asset manifest once at start; a slot whose file is absent shows the Rain Observatory or Aria painting at the crop that suits it, and an unreadable file falls back in the image's error builder, so no moon is ever blank. Catalog packs and tracks may carry an optional `art` (a slot id or a bundled `assets/art/` path; absent in older catalogs, ignored when unreadable); a downloaded recording that replaces the rain shows it. The stage moon, the bar cover, the flight, the library rows and the rituals panel all draw from the same lookup.

**Effects.**

| Effect | What it does | Cost |
|---|---|---|
| Picture change | Recording, track, ritual or journey stage changes crossfade the picture over 750 ms; while sound plays the picture drifts in a 64 s Ken Burns loop (at most 5 % closer, 1.8 % across, inside the brief's safe area). | `AnimatedSwitcher` fade of two textured layers; the drift is a `MatrixTransition` layer transform over a `RepaintBoundary`, so the decoded picture never repaints. |
| Live scene layer | A faint layer inside the moon per recording: window drops running down glass and beads, gutter drips that gather, fall and ring, fine roof streaks, rain sheets with slanted streaks (terrace heavier), sideways mist banks and wisps for wind, dust motes in lamp light for the piano. The mix shows each audible layer. Intensity is the level the layer is heard at (`ListeningSession.heardLevel`: slider, mute, solo, journey ramp, preview); at zero it is off. | One `CustomPainter` (at most about 80 lines, dots and two to four gradient shaders) behind its own `RepaintBoundary`, driven by one 60 s controller; levels arrive by `ValueNotifier`, so nothing rebuilds per frame. |
| Moon wanes | While the sleep timer runs the moon goes from full to an 8 % crescent with the share of time left (`sleepEnd`, `remaining`, `sleepLength`), its halo dims with it, and the stage darkens a little across the timer and further during the session's real 20 s audio fade (at most 50 %). Setting or cancelling eases over 1.2 s; the per-second countdown applies directly. | A shadow path and one rectangle, repainted at most once a second by notifier; a ticker only during the 1.2 s ease. |

**States.** Playing: drift and layer run. Paused: the drift holds where it is, the layer fades out. Level zero: no layer. Timer off: full moon, no dim. Reduced motion: picture changes are instant, no drift, no layer, full moon and no dim. App hidden, screen off, stage collapsed or travelling: tickers stop (`sceneMayMove`: resumed lifecycle, `TickerMode`, motion allowed).

**Responsive and platform.** The moon keeps its sizes from §6 (phone 62 % of the width up to 300 px; wide stage up to 420 px; immersive up to 560 px); the layer scales with the disc. The rituals panel shows its picture as a 96 px moon beside the practice title (72 px under 360 px wide), the same on every platform. Android, iOS, macOS, Windows and Web behave the same; on Web and desktop a hidden tab or minimised window stops the tickers through the lifecycle.

**Rejected** (superseded by §14). A full-screen photo behind the stage (the moon is the window), particles over the whole sky that would read as an audio meter, a fake countdown animation, colour per recording on chrome, a crossfade on every level change.

## 10. Downloads & storage, pack cards (option A, 29 November 2026)

The owner reviewed the tablet screenshot of Downloads and chose option A. Problems named: a heavy paper-filled Download pill (it read as a light-theme button on the night ground) beside an outlined "View subscription" and a red text "Remove collection", three button styles and no hierarchy; on the tablet everything hugged the left of each card with "Available offline" floating top right; recording rows had a bare play triangle with no visible hit area and a long credit line ("U.S. National Park Service (source credit) · Public-Domain-Verified"). Process: `design-taste-frontend` app run (the page keeps the `true-black-flat` face and moon covers of §6 to §9; no new style was dealt, this is one component inside an existing screen) and `frontend-ui-engineering` (this contract before code).

**Question.** *What is on this device, and what can I add?* Each card answers it for one collection in one glance: picture, name, access, size, and one state on the right.

**Inventory.** 50 packs (100 free recordings, the rest behind `sonvella_premium_monthly`), 1 to 60 recordings and 2 MB to 470 MB each; 983 recordings; licences CC0 (887 sources), Public-Domain-Verified (63), CC BY 4.0 (38), CC BY 3.0 (11); credits from one word to a 200-character sentence. A listener opens Downloads a few times a month, mostly on a phone; the commonest jobs are download one collection, play or add one recording, and check what is already offline.

**Card.** Left: the pack's moon cover (56 px, `packCover`), name (two lines at most), the Free or Premium badge, "N recordings · size". Right: exactly one compact action, the only coloured control on the card:

| State | Right side | Status line under the meta |
|---|---|---|
| Missing, failed, cancelled, unavailable | "Download · 131 MB" (size of what the tap adds, dependencies included) as a tonal mint pill, mint text on mint at 16 %; under 400 px card width it shortens to the download glyph and the size, with the full label as its semantics | failed: the store's error in `negative` (full disk says so); cancelled and unavailable: their sentence in `soft` |
| Premium without an active subscription | lock glyph + "Premium", same tonal pill in `amber`, opens the subscription dialog | none |
| Queued, waiting for Wi-Fi, paused, confirming, downloading, installing | a 40 px progress ring (determinate when the store gives bytes, else indeterminate) with an × inside when the store can cancel (48 px hit area, "Cancel download of …") | the state's sentence, with "· 43%" when known; paused in `negative`. Confirming on Android shows "Continue download" as the tonal pill instead of the ring |
| Ready (or an update waiting) | ✓ "Offline" in mint, not a button | update: its sentence in `soft` |
| Removing | the ring, indeterminate, no × | "Removing…" |

The quieter actions, "View subscription" (premium packs on a store build) and "Remove collection" (ready and not needed by another pack), live in a "⋯" menu at the right end of the disclosure row; removing asks first ("Remove … from this device?", saved mixes keep the recordings and ask for them again). The disclosure row "Show recordings ▾" stays on the left of that row. The page's result line, the bottom snack bar, restore purchases and check for new collections are unchanged.

**Recording row.** A round play/pause control (40 px disc in `raised`, mint while playing, 48 px hit area, label "Play …" / "Pause"; disabled and faint until the collection is offline), title (one line), "duration · short credit", favourite, add to mix. The short credit is the source in a few words and the licence's short name: known sources by mapping ("U.S. National Park Service (source credit)" → "NPS"), otherwise the credit without parentheses cut at the first comma or full stop and at 28 characters; licences "CC0", "Public domain", "CC BY 4.0", "CC BY 3.0". CC BY credits are never replaced by a mapping, only trimmed, so the author's name stays in the row. Tapping the title and credit (or long press, or the screen-reader action) opens "Credit and licence": title, recorded by, full credit, licence with its full name and address, source address. Nothing is fetched.

**Responsive.** The column stays at most 760 px and centred; at 320 the card keeps cover, text and the short action on one row, the ⋯ and disclosure on the row below; text scales to 200 % by wrapping the name and meta, never the action. Platform behaviour is the same on Android, iOS, macOS, Windows and Web; the menu and the sheet use the platform's back and Esc.

**Accessibility.** Each action is a button with a full label ("Download Harbour at night, 24.8 MB", "Get Premium for Harbour at night", "Cancel download of …"); progress is announced through a live region; status never relies on colour alone (glyph and words). Contrast: mint and amber text on their 16 % tint over `surface` stay above 4.5:1.

**Rejected.** A paper-filled Download pill, three button styles in one card, a red text button at rest, a full-width progress bar plus a button, icon-only actions without labels, licence ids shown raw, dropping a credit that a licence requires.

## 11. UI audit fixes (29 November 2026)

The owner approved every small item of `docs/UI_AUDIT_2026-11-29.md` plus credits (#1), desktop pushed pages (#3) and tablet layouts (#5). Process: `design-taste-frontend` app run (the `true-black-flat` face, moon signature and palette kept; no new style dealt, these are components inside existing screens) and `frontend-ui-engineering` (this contract before code).

**Sound credits.** Question: *who made this recording, and under which licence?* Job: find one recording's credit among about 1,000, and show every credit a licence requires. Primary action: search. Layout: header, one line (recordings and recordists), search, licence chips with counts (All, Credit required, Public domain, CC0), then groups by licence (CC BY first) and by recordist (name, count, source names), five rows each then "Show all N". A row is the readable title (no extension or underscores; a bare number takes its source page's name) and the short licence; it opens the credit sheet: recorded by, the full attribution line, licence name and deed, source address, all selectable, nothing fetched. States: loading (spinner in place), error (one sentence), no match (sentence and Show all). Rejected: file names as headings, URLs inline, one flat list, dropping any attribution text.

**Responsive.** Pushed pages keep one centred column (Downloads 640 px, credits 760 px, legal 720 px) at every width; on a tablet or desktop they sit beside the navigation. Dialogs are 280 to 560 px wide. Desktop mixer rows are one step larger (16/13.5/15) and the mixer column is 440 px from a 1200 px window.

**Small items.** Mute keeps its pill inside a 48 px tap area. The mix code is one line (start…end) in the UI face with Copy code as the filled action; the whole code shows, selectable, only when the clipboard fails. Breathe at rest shows "Breathe in · 4" and a faint ring at full size. Phone sections have one header (title beside the timer). The player bar always says what plays. Filter chips wrap; a chosen chip is raised, outlined in light and set in 600. A saved mix shows its rain recording's moon; "N of 40" appears above 30 mixes. Length counters appear in the last quarter of the limit. Downloads: one intro line; the Premium pill reads Unlock; a pack that brings a required one says "Includes Terrace rain (10.6 MB)".

**Subscription sheet.** Premium is sold monthly or yearly. The sheet lists the store's plans as two choices, yearly first and chosen, with "Save N%" computed from the two store prices (rounded down, same currency only), then the chosen plan's price and renewal, the store's cancellation terms and the legal links, and Continue to store. Rejected: a hard-coded saving or price, a plan the store does not sell, a pre-ticked upsell hidden below the fold.

## 12. Player widgets (29 November 2026)

The owner asked for a player widget on the home screen and on the lock screen, on Android and iOS. Process: `design-taste-frontend` app run (the dealt `true-black-flat` face and the moon signature kept; a widget is a glance, not a screen to work in) and `frontend-ui-engineering` (this contract before code).

**Inventory.** One current entry (world mix, a layer alone, a saved mix, or a downloaded recording alone): title, one detail line, its picture (`ArtSlot`, cropped square). Playing, paused, preparing or failed. A sleep timer of 1–720 min (end time, length, minutes left). Saved mixes 0–40 (names 1–64 chars), favourite entries 0–4. The listener glances at it in bed, on the lock screen or between tasks; the jobs, by frequency: pause or resume, set or cancel the sleep timer, start a mix they like, open the stage.

**Question.** *What is playing, and how long until it sleeps?* The moon (the entry's picture in a circle) and its title are the biggest things; the time left is the second line. **Finding:** the time left, counting down live (Android `Chronometer`, iOS `Text(timerInterval:)`), never a stale number. **Signature element:** the moon wanes, as on the stage: while a timer runs a thin ring around the moon cover shows the share left (Android ring drawn by the widget from the sent fraction; iOS `ProgressView(timerInterval:)`, live). **Primary action:** the paper pill (play / pause), the stage's one primary control, inverted paper on night.

| Widget | Size | Shows | Taps |
|---|---|---|---|
| Android small | 2×1 (min) to 2×2, resizable; also offered on the lock screen where Android supports keyguard widgets (tablets, Android 16) | Moon cover with the timer ring, title (serif), detail or "Sleeps in m:ss", the paper pill | Pill: play / pause; anywhere else: open the stage |
| Android medium | 4×2, resizable to 5×3 | The small widget's row, then "Quick start": three mixes, then the timer row 15 · 30 · 60 min · Off | A mix starts it; a time sets the timer; Off cancels it |
| iOS systemSmall | small | Moon, title, time left, the pill | Pill (App Intent), rest opens the app |
| iOS systemMedium | medium | As Android medium (three mixes and 15 · 30 · 60 · Off) | App Intents |
| iOS accessoryCircular | lock screen | Play/pause glyph inside the timer ring (full ring when no timer) | Play / pause |
| iOS accessoryRectangular | lock screen | Title, "Sleeps in m:ss" or the detail, play/pause | Play / pause |
| iOS accessoryInline | lock screen | "Title · 22:41", the countdown live while a timer runs, else the title | Opens the app |
| iOS Live Activity | lock screen, Dynamic Island | While a sleep timer runs and sound plays: moon, title, live countdown | Opens the app |

**Quick start.** Saved mixes newest first, then the favourite entries, then the bundled entries (world, Rainfall, Field wind), always three, so a new listener's widget is never empty and a regular's shows their own mixes. A mix that needs a download or Premium loads like it does in the Library (missing layers are skipped and named in the app); a mix deleted since the widget drew it does nothing and the widget redraws.

**States.** Empty (the app never played anything, or the widget was placed before the first launch): the moon outline, "Nothing playing", "Tap to open"; the whole widget opens the app. Paused: the last entry and Play. Preparing: the pill shows the pause glyph dimmed, "Preparing…". Failed (`playError`): "Couldn't start · tap to open". Timer off: no ring, the detail line instead of the countdown. Offline: nothing changes (the bundled collection always plays). A Premium recording whose access lapsed: the app refuses to play it as it does in-app, the widget falls back to Paused.

**Platform behaviour.** Android: the widget draws only strings, the cover file and the fraction the app sends (`lib/player_widgets.dart` → `PlayerWidgets.kt`); taps go to a broadcast receiver that hands the action to the running engine, or starts the engine without a window (`AudioServicePlugin.getFlutterEngine`), so playback starts without opening the app; the body opens the stage. Lock screen on phones is the media notification (public visibility, artwork, title, time left). iOS: the app writes the same state to the App Group; buttons are `AudioPlaybackIntent`s, which the system runs in the app's process, so audio starts without opening the app; the app reloads the timelines on every change.

**Type.** iOS widgets bundle Spectral Light. Android titles use the system serif: a launcher inflating RemoteViews ignores the app's `@font` resources (checked on API 35, the title fell back to Roboto), and drawing text as bitmaps would lose scaling and TalkBack text.

**Accessibility.** Every button has a spoken label from the app's strings ("Play Rain Observatory", "Pause", "Set sleep timer to 30 min", "Cancel sleep timer", "Start Night rain"); the cover is decorative; text uses sp and wraps to one line with ellipsis; contrast as the stage (paper on ground 18:1, secondary ≥ 7:1); dark only, like the app (D27), whatever the system theme.

**Rejected.** Material You dynamic colour (the night sky and paper pill are the brand on a home screen full of tinted widgets), a seek bar (beds have no position), a level slider in the widget (sliders cannot be built in RemoteViews and WidgetKit), skip buttons (no queue), a per-second widget refresh (the countdown is the system's own live text), a mix list longer than three.

## 13. Noise, scenes, next, bedside clock and welcome (28 December 2026)

Approved by the owner on 28 December 2026. Not approved, so absent: a one-tap "Tonight" button, any price change, a baby shelf.

**Noise shelf (free).** Question: *which noise?* Three moons of equal weight at the top of the Library: white, pink, brown. One touch plays at once, the next pauses; nothing opens. Each noise is a bundled 40 s loop (`noise_*.flac`) and behaves like a downloaded recording by its id (`noise-white`): alone, in the mixer, in saved mixes, favourites and Drive sync. States: rest, playing (paper disc, rings). On a phone on its side the shelves come after the sounds, so rows still show above the mini player.

**Sound scenes.** Question: *where do I want to be tonight?* Tall pictures side by side, all of them on their own page (as many across as fit, two at 320 px). A scene is a name, a picture and a mix of recordings the app owns (`lib/content/sound_scenes.dart`); ten now, laid out for forty. Four are free; a scene is Premium exactly when one of its packs is. A picture carries Play, "playing", or a download arrow, and the word Premium. A scene that needs recordings opens a sheet: picture, packs with sizes, one step (Download, Continue, See Premium, Listen now). It never starts by itself after a download. Windows and Web have no store packs and show only the scenes made from bundled sounds.

- Opening a scene never costs the listener their own mix: anything else in the Library brings that mix back, also after a restart. Levels may be moved and sounds removed inside the scene; Reset levels restores it as made.
- The stage, mini player, widgets and lock screen use the scene's name and picture. The heart keeps the scene itself.

**Next.** Lock screen, notification and headset only. It stays within what plays: noise, the recordings of a collection, saved mixes, scenes that are ready here, otherwise the next rain recording. It never opens the app and never lands on silence.

**Bedside clock (free).** Question: *what time is it?* Amber figures and a small moon on true black, from the stage and the timer sheet. The moon wanes with the sleep timer. The first touch only wakes the controls (glow in three steps, play, close) for six seconds; with a screen reader they stay. The face moves a little every minute against burn-in. The screen is kept on while the clock is open. Contrast at rest is low on purpose; awake it passes.

**Welcome film.** Shown once, to a new listener only, and again from Settings > About. Three parts, about 18 seconds, turning by themselves; the moon goes through all of them: it opens onto three places, sinks into the strands, and wanes into the bedside clock. Skip and the last button only open the Library. A hand on it stops the turning; reduced motion shows each part at rest. It supersedes the no-onboarding half of D27.

**Rejected.** Autoplay after a download, a slider under the noise moons, category icons on scenes, a "next" button on home-screen widgets, an alarm.

## 14. Living places (28 December 2026)

Owner, 28 December 2026: art, animation and effects are the weakest part of every app; no picture may look built from geometric shapes. This section replaces §6's sky and halo, §9's effects and the breathing orb. Process: `design-taste-frontend` app run and `frontend-ui-engineering`. Reference: Portal's store listing and a published review (full-screen moving places, controls that leave, breathing patterns, a plain focus timer), with the notes on Calm, BetterSleep, Dark Noise and myNoise in [the research](COMPETITOR_RESEARCH.md).

**Face and signature.** *The place is alive.* The painting fills the top of the stage and moves only where it would: rain falls where the picture is open to the sky, drops run down where there is glass, water shimmers, grass leans, a fire and lamps waver. It replaces the moon porthole, its rings, dots and drawn lines.

| Screen | Its question | What answers it |
|---|---|---|
| Stage | What am I hearing? | The place, edge to edge, its weather at the levels heard; the name and Pause at its foot. |
| Full screen | Nothing to do now | The place alone and its name. |
| Focus | How long is left? | The desk by the window; the time over it. The lamp burns lower through the plan and very low in a break. |
| Breathe | In or out? | The whole picture comes nearer and brighter over the real length of the in-breath and sinks back over the out-breath; the cue in words. |
| Journey | Where am I? | The stage you are in fills the panel; three small windows show the way, the one you are in lit. |

**States.** Playing: alive. Paused: it settles back in about two seconds to the untouched painting and stops drawing. Level zero: that weather stops. Sleep timer: the painted lamps burn down with it and the screen dims as before. Reduced motion: the still painting, no frames; the breath changes state without travel. Hidden app, screen off, stage closed or covered: no frames. Shader missing: the still painting.

**Cost.** One fragment shader (`shaders/living.frag`, no library), one painting and one small map in memory, 30 frames a second at most, one scene drawn at a time (the stage's stops behind full screen). Phone battery and heat are not measured yet.

**Wide windows.** The painting takes the left column with the title inside it; the mixer stays on the right. On its side a phone keeps picture and transport on the left.

**Rejected.** Falling particles over the controls, lightning that flashes (the storm only swells, slowly), video loops (size, battery), stars or rings drawn in code, a separate animation for every tile (only the scene that plays moves on its card).

**Removed the same day** (checked against comparable apps first): the distraction counter in Focus (not found in what we read of Noisli, Portal, Endel, Tide, Brain.fm or Forest) and Solo on each strand (not found for BetterSleep, Noisli, A Soft Murmur or Soundscape Mixer). Also removed, on the owner's rule that weak evidence does not save a feature: mix codes (A Soft Murmur, Noisli and myNoise share mixes too, but as a link; ours was a string that only works inside Sonvella, and Drive sync already moves mixes) and the three nature mixes (Noisli's ready Combos are what our Scenes already are). Saved mixes are untouched; codes copied earlier can no longer be pasted.
