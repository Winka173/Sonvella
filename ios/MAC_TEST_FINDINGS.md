# Sonvella: Mac session findings (2026-11-29)

## Done on the Mac

- The raw sources were copied from the USB with rsync; `content/sources/catalog-intake/opengameart` came from `sonvella-sources-opengameart.zip` (816 files).
- `content_release.py --plan content/release-plan.json --apple-archives` passes (983 assets; every `originalFile` digest matches). Plan dir on the Mac: `build/store-content/1a8c5bbeb3770b54` (Apple `.aar` packs built).
- Registry fix pushed in b089aa1: 8 entries `oga-rain-loopable-1..4` (and `-mp3-alternate`) had the titles "1".."4" -> "Rain Loopable N" / "(MP3 alternate)". Please also make `tools/audio/plan_release.py` stop producing numeric-only titles (the source files are named `1.ogg`..`4.ogg`).
- `configure_apple_store.rb ios <plan> group.studio.sonvella.sonvella.content` ran OK (output not committed).
- Note: the USB copy of `content/source-manifest.json` and some provenance JSON files are OLDER than git (e.g. "1" instead of "Space portal 1"), so they were restored from git after the rsync.

## BLOCKER: `tools/project/build.py ios --store-plan <plan>` fails the asset gate (K12)

AGENTS.md forbids bypassing the gate for a store artifact, so the iOS build is stopped until these are registered:

- Unregistered bundle assets (15): `assets/art/` journey_approach, journey_dome, journey_clearing, ritual_focus, ritual_journey, ritual_breathe, rain_roof, rain_outdoor, rain_gutter, rain_roof_gutter, rain_window, rain_terrace, wind_field, cover_world (`.webp`), and others in the same log.
- Unregistered platform image: `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_monochrome.png`.
- `scene_art.json`: "Missing modification history" on scene rows, e.g. `scene.ritual.breathe.art`, `scene.ritual.journey.art`, `scene.journey.approach.art`, `scene.journey.dome.art`, `scene.journey.clearing.art`.
  Reproduce: `python3 tools/project/build.py ios --store-plan <plan-dir>` (or run `tools/audio/validate.py`).
  After the fix is pushed, the Mac runs: `git pull`, then `build.py ios --store-plan build/store-content/1a8c5bbeb3770b54`, `flutter build ipa --release --obfuscate --split-debug-info=build/symbols --build-number=8`, upload, and rename the ASC version 0.2.1 -> 0.2.4.

## Windows session 2026-11-29: status

- K12 asset gate: fixed in 417ec87. The 13 scene pictures, the media cover, the adaptive foreground (`.webp`) and the themed icon now have registry rows with their modification history, taken from `content/provenance/visual-manifest.md`; the file digests were checked. Credits were regenerated. `plan_release.py` now refuses a numeric-only title, and the source manifest names Rain Loopable 1-4.
- `validate.py` (development) passes: 1100 assets.
- Still blocking `build.py ios --store-plan` (`validate.py --release`): about 110 artwork rows (launcher/macOS icons, 50 pack covers, scene pictures, track art) are `commercialUse/redistribution/licenseReview/qualityReview: pending`. Approving them is the owner's decision, like D20 for the audio. Do not edit these fields on the Mac. Once the owner approves on Windows and it is pushed: `git pull`, then rerun step 1 of `MAC_AGENT_SUBMIT.md` from `build.py`.
- Artwork approval: the owner approved all 104 artwork rows for release (D30, 2026-11-29). `validate.py --release` now passes (1100 assets). On the Mac: `git pull`, then `build.py ios --store-plan build/store-content/1a8c5bbeb3770b54`, `flutter build ipa ... --build-number=8`, upload, and rename the ASC version 0.2.1 to 0.2.4.

## Mac 2026-11-29 evening: build and upload
- `build.py ios --store-plan build/store-content/1a8c5bbeb3770b54` PASSES after: inventory rows for google_sign_in (70aba3e), BackgroundAssets availability 26.4 + configure_apple_store.rb phase order / StoreDownloader team+name (ba4fbcb).
- Note: `dependency_audit.py --check` also fails on macOS because the Flutter SDK license hash differs (Mac a598db94…, Windows a3a9fd82…; Windows checkout line endings?). The Mac regenerates that row locally and does not commit it. Please make the audit hash line-ending independent.
- Sonvella 0.2.4 (8) uploaded, processed (VALID), attached to the 0.2.4 version (renamed from 0.2.1). Mac TestFlight smoke: plays audio, no crash.
- **OPEN: Apple-hosted asset packs do not upload.** Transporter (signed in, app Sonvella 6839960742 chosen) fails for `sonvella.asmr.textures.aar` with:
  - `Failed to get the list of asset packs for Apple ID '6839960742'. (-19243)`
  - `There is an error with a URL parameter (400) Found invalid values: sonvella.asmr.textures`
  App Store Connect shows no Asset Packs section for Sonvella. Please check the Apple asset pack ID format produced by content_release.py (the manifest id `sonvella.<pack>`; maybe dots or the prefix are not accepted) and whether the app record needs Managed Background Assets enabled first. The 50 `.aar` files are on the Mac in build/store-content/1a8c5bbeb3770b54/apple/archives.
  - **Windows 2026-11-29 night: fixed in code, needs a rebuild on the Mac.** App Store Connect accepts only letters, digits and hyphens in an asset pack ID (reports: Apple forum thread 818337, bible-on-site PR 2531). `content_release.py` now writes `sonvella-<pack>` (e.g. `sonvella-asmr-textures`) and the catalog pack is `sonvella-catalog` (`AppleContentBridge.swift` reads that id). The old `.aar` files carry the dotted ids, so delete `build/store-content/1a8c5bbeb3770b54/apple` and regenerate:
    1. `git pull`, then `python tools/audio/content_release.py --plan content/release-plan.json --apple-archives` (the plan hash changes, so the folder name will differ);
    2. run `configure_apple_store.rb` again so the app build carries the new ids, then rebuild and upload the app;
    3. if App Store Connect still shows no Asset Packs section, check the app record (App Information / Capabilities) for Managed Background Assets or Apple-Hosted Background Assets and turn it on before uploading the packs; upload the audio packs first, `sonvella-catalog` last.

## Full test pass 2026-11-29 night (Mac TestFlight 0.2.4 (8) + iPhone/iPad simulators, debug build)
Payments and Drive sync were left out on purpose (owner: later). Pack downloads fail with 'Not Found' because the asset packs are not uploaded yet (the ID change 0a029b2 is being applied on the Mac now).

# Sonvella full functional pass (agent, 2026-11-29)

Builds: Mac = TestFlight 0.2.4 (8) "Sonvella" in /Applications (Designed for iPad, macOS 27.2). Simulators = debug build 0.2.4 (8) `studio.sonvella.sonvella` from `build/ios/iphonesimulator/Runner.app`, fresh install on iPhone 18 Pro Max sim (iOS 27.2) and iPad Pro 13-inch (M5) sim (iPadOS 27.2).
Scope (owner): payments/subscription (T2-T6, T33-T35 purchase parts, M5) and Drive sync (T7, T8, T36, T37, M6) = NOT RUN (later).
Audio: not heard; "playing" = app UI state + `pmset -g assertions` audio-out assertion owned by the app's pid (+ MediaRemote PlaybackRate in the sim log).
Apple-hosted asset packs not uploaded: every pack download fails at lookup (sim log: `AssetPackManager ... "sonvella.free.nature.1" couldn't be looked up: HTTP "Not Found"`), so cases that need a downloaded pack are NOT RUN (blocked).
Screenshots of failures: `~/Documents/IOS_TEST_RESULTS/sonvella_shots/`.
Simulator text size, appearance and language were reset at the end (large / light / device language).

## Counts

| Device | PASS | FAIL | NOT RUN |
| --- | --- | --- | --- |
| iPhone sim (T1-T46) | 17 | 2 | 27 |
| iPad sim (T1-T46 + P1-P13) | 12 | 2 | 45 |
| Mac (T1-T46 without T45, + M1-M14; widgets under M8) | 27 | 2 | 30 |

## Results

| id | device(s) | result | note |
| --- | --- | --- | --- |
| T1 | iPhone sim / iPad sim / Mac | PASS / PASS / PASS | Opens on Listen stage, Rain Observatory, no onboarding, no permission prompt. Mac was not a fresh install. |
| T2-T6 | all | NOT RUN | owner: payments later. (Seen in passing on iPhone sim: plan sheet lists only Monthly $4.99, no yearly; yearly product not created yet per MAC_AGENT_SUBMIT.) |
| T7, T8 | all | NOT RUN | owner: Drive later |
| T9 | all | NOT RUN | Airplane/Wi-Fi off would cut the network of other sessions running on this Mac |
| T10 | iPhone sim / iPad sim / Mac | PASS / PASS / PASS | Killed and relaunched: reopens on Listen stage with the mix (Resume). Search text typed before kill is not kept (transient, reopens on Home: acceptable). iOS eviction not tried. |
| T11 | iPhone sim / iPad sim / Mac | FAIL / FAIL / NOT RUN | Max accessibility size: words broken mid-word, overflow stripes, bottom bar and mini player overflow. See FAIL list. Mac: no Dynamic Type for iPad apps. |
| T12 | iPhone sim / iPad sim / Mac | PASS / NOT RUN / PASS | Light <-> dark while open: stays dark (by design) |
| T13 | all | NOT RUN | device (VoiceOver) |
| T14 | iPhone sim / iPad sim / Mac | PASS / NOT RUN / PASS | iPhone: device language vi -> stage, Rituals, tabs fully Vietnamese with diacritics. Mac: in-app Tiếng Việt -> Settings, Library, Downloads complete. |
| T15 | iPhone sim / iPad sim / Mac | PASS / PASS / PASS | English |
| T16 | iPhone sim / iPad / Mac | PASS / NOT RUN / NOT RUN | Arabic: clean fallback to English (LTR), nothing clipped |
| T17 | iPhone sim / iPad / Mac | PASS / NOT RUN / NOT RUN | Japanese: clean fallback to English |
| T18 | iPhone sim / iPad sim / Mac | PASS / PASS / PASS | Play/Pause toggles; audio-out assertion owned by the app. Silent switch: N/A on sim/Mac. |
| T19 | iPhone sim / iPad / Mac | PASS / NOT RUN / PASS | iPhone: app sent to background (Settings opened) 20 s, still playing. Lock screen not possible on sim. Mac: keeps playing with another app in front (but see M14 for closing the window). |
| T20 | iPhone / iPad / Mac | NOT RUN / NOT RUN / PASS | Mac Control Center Now Playing: cover, "Rain Observatory", "Outdoor rain - Sonvella", "Outdoor rain · 1 min left" while the timer ran; pause and play from there work and the app follows. Sim: no lock screen / headset. |
| T21, T22 | all | NOT RUN | device (calls, Siri, headphones) |
| T23 | iPhone sim / iPad / Mac | PASS / NOT RUN / PASS | Sheet 15/30/45/60/90 + custom; custom 1 min: top bar 0:57 countdown, paused at ~60 s (fade not audible). Live Activity: NOT RUN (device). |
| T24 | iPhone / iPad / Mac | NOT RUN / NOT RUN / PASS | Mac: Solo Wind greys Rain/Piano (values struck through); Rain fader drag 77% -> 37%; Reset levels restores 77%. |
| T25 | iPhone sim / iPad sim / Mac | PASS / PASS / PASS | Covers shown on collection rows and pack rows that were on screen (not all 50 counted one by one). |
| T26 | iPhone sim / iPad / Mac | PASS / NOT RUN / PASS | Error path (packs not uploaded): banner + snackbar "Could not download this collection. Check your connection and available storage, then try again." No crash/hang. The size/free-space dialog is never reached because the lookup fails first (`downloads_page.dart` shows it after the lookup). |
| T27-T30 | all | NOT RUN | blocked: no pack can be downloaded (asset packs not uploaded) |
| T31 | iPhone sim / iPad sim / Mac | PASS / PASS / PASS | Force-quit and reopen: mix and settings kept (no downloads exist) |
| T32 | iPhone / iPad / Mac | NOT RUN / NOT RUN / PASS | Mac: Focus clock counts 25:00 -> 24:50, End session; Journey "The approach" 8:56 counting, End journey returns to Rain Observatory still playing (before the journey a single recording, Outdoor rain, was playing on its own; it returns to the mix, not to that single recording). |
| T33 | iPhone sim / iPad / Mac | PASS / NOT RUN / NOT RUN | Free: premium packs show "Unlock" (lock icon) instead of Download; tapping opens the Sonvella Premium sheet (price, renewal text, Terms, Privacy, Cancel / Continue to store). Not continued. |
| T34 | iPhone sim | NOT RUN | Restore purchases opens "Sign in to Apple Account" (password needed). Cancelled -> snackbar "The store could not verify this subscription. Try again later." (clear, no crash). |
| T35 | all | NOT RUN | owner: payments + packs not uploaded |
| T36, T37 | all | NOT RUN | owner: Drive later |
| T38 | iPhone / iPad sim / Mac | NOT RUN / PASS / PASS | Language, Backup & sync, Downloads & Storage, About "Version 0.2.4" = TestFlight 0.2.4 (8) |
| T39 | iPhone / iPad sim / Mac | NOT RUN / PASS / PASS | No Delete-all-data row in Settings (by design); app removal = delete app (sim uninstall + reinstall gave a clean first run) |
| T40 | iPhone sim / iPad / Mac | PASS / NOT RUN / PASS | Vietnamese Settings, Library, Downloads incl. pack names ("Thiên nhiên cơ bản I", "Miễn phí", "Mở khoá") complete; ar/ja fall back to English cleanly |
| T41 | iPhone sim / iPad / Mac | PASS / NOT RUN / PASS | Stays dark in Light mode |
| T42 | iPhone sim / iPad sim / Mac | PASS / PASS / PASS | iPhone: bottom bar Library / Rituals / Settings + stacked stage; iPad: rail, stage + mixer side by side in landscape; Mac: rail, compact icon rail at minimum window |
| T43, T44 | all | NOT RUN | device (Low Power, thermals, overnight) |
| T45 | iPhone sim | FAIL (sim, needs device confirm) | Medium widget added to the Home Screen (small + medium offered). Works with the app in background: play/pause, 15 min sets the timer, tiles. Problems: see FAIL list. Lock Screen widgets / Live Activity: NOT RUN (sim). |
| T46 | all | NOT RUN | blocked: packs not uploaded |
| P1 | iPad sim | PASS | Portrait <-> landscape via DeviceHub rotate while playing: rail left in landscape, rail + stacked stage in portrait; playback continued. Upside-down not tried. |
| P2 | iPad sim | PASS | Landscape: rail, stage, mixer beside it; Library fills the width (shelf + Downloads column) |
| P3, P4, P5 | iPad sim | NOT RUN | tooling (Split View / Slide Over / Stage Manager gestures not drivable) |
| P6 | iPad sim | PASS | Hardware keyboard: Space play/pause, Cmd+1 opens Library. Tab focus not checked on iPad (see M3). |
| P7 | iPad sim | NOT RUN | tooling (hover / secondary click) |
| P8 | iPad sim | NOT RUN | not checked (no reorder seen in the UI) |
| P9 | iPad sim | NOT RUN | sim uses the Mac hardware keyboard (no on-screen keyboard) |
| P10 | iPad sim | NOT RUN | time (widgets checked on iPhone sim and Mac) |
| P11 | iPad sim | FAIL | Same as T11: rail labels overflow (red overflow stripes), mini player "BOTTOM OVERFLOWED BY 63 PIXELS", titles broken |
| P12 | iPad sim | NOT RUN | 10-minute return not done; quick switches via relaunch OK (T10) |
| P13 | iPad | NOT RUN | device (Bluetooth route) |
| M1 | Mac | PASS | Opens in a window with the iPad layout; build 8 = sim build 8; project has no SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD=NO (default on); Xcode UI not opened |
| M2 | Mac | PASS | Min window 515x351 = compact icon rail, usable; 1100x760 and full screen (AXFullScreen) re-flow with mixer + "Also in the collection"; state kept |
| M3 | Mac | FAIL (minor) | Click/drag faders OK; typing, Cmd A / C / V / Z in Library search OK; **no visible focus indicator after 9 Tab presses**. Right-click / two-finger scroll: tooling, not tested. |
| M4 | Mac | PASS | Space = play/pause; Cmd+1/2/3 = Library/Rituals/Settings; Cmd+L = Listen stage. Media keys F7-F9: tooling, not tested. |
| M5, M6 | Mac | NOT RUN | owner: payments / Drive later |
| M7 | Mac | PASS | No camera/photo/mic features; Info.plist has no camera/photo/mic usage strings; nothing requested |
| M8 | Mac | PASS | Widget gallery (Notification Center > Edit Widgets, search "Sonvella"): small + medium "Play, pause and the sleep timer". Added both to Notification Center and to the desktop. Content: cover, title, detail; medium adds 3 quick-start tiles (Rain Observatory, Outdoor rain, Field wind) + 15/30/60/Off. Taps: play/pause (app follows), 15 min -> "Sleeps in 14:56" + ring, live; Off cancels; tile "Outdoor rain" starts that recording. With the app quit, tapping play on the desktop widget started playback in the background without opening a window. |
| M9 | Mac | PASS | No notification permission asked (no notification code in app); Now Playing shown in Control Center and controllable (see T20). Live Activity: not applicable on Mac. |
| M10 | Mac | PASS | Cmd Q while on Listen -> reopen: single window, mix kept (Resume). Closing the window = app quits (see M14). |
| M11 | Mac | PASS | macOS Light <-> Dark: app stays dark (by design). Language via in-app switch works; System Settings per-app language not tried. |
| M12 | Mac | NOT RUN | VoiceOver would take over the shared Mac |
| M13 | Mac | NOT RUN | Wi-Fi off would cut other sessions |
| M14 | Mac | FAIL | Plays on the built-in speakers (audio-out assertion) and continues while another app is in front, but **closing the window (red button) terminates the app and stops the audio**. Output-device switch and media keys not tested. |

## FAIL details

1. **T11 / P11 – Largest Dynamic Type breaks layouts (iPhone sim, iPad sim).**
   Steps: `xcrun simctl ui <sim> content_size accessibility-extra-extra-extra-large`; open Listen stage, Settings, Library > Collections to download.
   Expected: no cut words, no overlap, controls reachable (scrolling fine).
   Actual: iPhone – stage title "Rain Obs / ervatory" broken mid-word; Downloads page title "Downlo…", pack names "For / e…", "re / cord / ings", yellow-black overflow stripes on the "Show recordings" row; Settings: language rows packed together, mini player "BOTTOM OVERFLOWED BY 63 PIXELS", bottom bar labels overflow. iPad landscape – rail labels overflow (red RIGHT OVERFLOWED markers), mini player bottom overflow 63 px, stage title wraps over the mixer area.
   Shots: `sonvella_shots/iphone_T11_stage.png`, `iphone_T11_settings.png`, `iphone_T11_downloads.png`, `ipad_P11_stage_landscape.png`, `ipad_P11_settings_landscape.png`.
   Guess (guess): no text-scale clamp; `lib/main.dart` (shell, rail and bottom bar, mini player), `lib/content/downloads_page.dart` (pack rows), `lib/now_playing.dart` / `lib/listening.dart` (stage title), `lib/design.dart` (type scale).

2. **T45 – iPhone Home Screen widget state (iPhone sim; needs real-device confirmation).**
   Steps: add Sonvella medium widget; force-quit the app (`simctl terminate`); tap the widget play pill; later, with the app in background, tap 15 min.
   Expected: sound starts without opening the app; pill shows pause while playing; "Sleeps in mm:ss" counts down live.
   Actual: first tap launched the app process but no playback (PlaybackRate 0 in the log); playback only started after two more taps; the pill kept showing ▶ while audio played until the app was brought to the foreground. After 15 min the widget showed a static "Sleeps in 15:59" while the app showed 14:44. (The same widget on the Mac desktop updated correctly and counted live, and started playback on the first tap with the app quit, so this may be simulator/debug-build specific.)
   Guess (guess): `ios/SonvellaWidgets/PlayerIntents.swift` (queued intent when no Flutter engine), `ios/Runner/PlayerWidgetBridge.swift` / `lib/player_widgets.dart` (widget reload after state change), `ios/SonvellaWidgets/SonvellaWidgets.swift` (timer end date written for `Text(timerInterval:)`).

3. **M3 – No visible keyboard focus indicator on Mac (minor).**
   Steps: Mac app, Listen stage, press Tab 9 times.
   Expected: a focus ring moves through controls.
   Actual: nothing visibly changes (Space and Cmd shortcuts do work, so keys reach the app).
   Guess (guess): `lib/design.dart` (`focusColor: paper.withValues(alpha: .14)` very faint on dark), `lib/main.dart` (root `Focus(autofocus: true)` + `CallbackShortcuts`).

4. **M14 – Closing the Mac window quits the app and stops playback.**
   Steps: Mac, play Rain Observatory, click the red close button.
   Expected (guide): audio continues in the background with the window closed.
   Actual: the process exits within seconds and the audio-out assertion disappears. (Playback with the app quit can be restarted from the desktop widget, which relaunches it windowless.)
   Guess (guess): iOS-native: `ios/Runner/Info.plist` (`UIApplicationSupportsMultipleScenes` = false; a Designed-for-iPad app without scene support terminates when its last window closes), `ios/Runner/SceneDelegate.swift`. May be accepted as platform behaviour.

## Other observations (not failures)
- Pack downloads: the error text blames "connection and available storage" while the real cause is "asset pack not found" (packs not uploaded); fine for users once packs exist.
- Mac first launch showed "Pause" (already playing) right after `open -a Sonvella`; later relaunches opened paused. Could not tell whether a previous session was still running; not reported.
- Widgets added on the Mac (desktop + Notification Center) and the medium widget on the iPhone sim Home Screen were left in place.

## Windows session 2026-11-30: answers to the full test pass

1. **T11 / P11, largest Dynamic Type: fixed.**
   - Text follows Dynamic Type up to 2x (`MaterialApp.builder` in `lib/main.dart`).
   - Navigation labels in the bar and the rail stop at 1.3x.
   - The mini player's two lines stop at 1.3x; the bar has a fixed height.
   - The stage display title stops at 1.4x, so "Rain Observatory" no longer breaks mid-word.
   - The version line in Settings shares its row with the logo instead of running out.
   - Tests: `test/large_text_test.dart` (phone and iPad landscape at 3.1x: stage, Library, Settings, no overflow) and two cases in `test/downloads_card_test.dart` (Downloads at 390 and 1024 wide at 2x).
   - Please retest T11 and P11 at accessibility XXXL on the simulators.
2. **T45, iPhone widget: no code change.**
   - The simulator ran a debug build. A Flutter debug build on iOS 14 and later cannot start its engine when iOS launches the app in the background (it needs the Flutter tool attached). That matches what you saw: the first tap launched the process with no sound, the play pill did not follow, and the widget showed a stale timer.
   - The same widget in the TestFlight build on the Mac started sound on the first tap with the app quit, and its timer counted live.
   - Please confirm T45 on a real iPhone with a TestFlight build (owner device), not the debug simulator.
3. **M3, focus ring on the Mac: fixed.** Tab now draws a ring around the focused control (`lib/ui/focus_ring.dart`, the same ring as the Handy apps and Sticky Wall, paper on the dark ground; nothing shows for touch or a click). Test: `test/focus_ring_test.dart`.
4. **M14, closing the window quits: accepted as platform behaviour.**
   - An iPhone or iPad app running on a Mac ends when its last window closes. Sound playing does not keep it alive.
   - Playback can be restarted from the desktop widget or Control Center, as you saw.
   - No change; the test guide should mark M14 as expected behaviour.

Rebuild Sonvella (build 9 or later) for the retest.


## Mac retest 2026-11-30 (build 0.2.4 (10))

Build 10 was uploaded and attached to version 0.2.4. The Mac has the TestFlight build. The simulators used a fresh debug build from b723220 at the largest accessibility text size. Screenshots are in the Mac folder `~/Documents/IOS_TEST_RESULTS/sonvella10/`.

| Case | Result | Note |
|---|---|---|
| P11 (iPad simulator, largest AX text) | FAIL (iPad sim), minor | Library, Rituals, the top of Settings and the mini player have nothing cut off. In Your mix the level value splits over two lines: "77" then "%" (also "28" / "%"). The version row was not reached. |
| T11 (iPhone simulator, largest AX text) | FAIL (iPhone sim), minor | PASS: sound detail (Aria) with the mini player, Rituals (Focus tab), and Settings top and bottom ("Version 0.2.4" wraps to 2 lines and is readable). FAIL: (1) the sleep timer sheet label "Other length (minutes)" is cut to "Other lengt…" (guess: `lib/controls.dart` ~178); (2) the Library header "Recently played" is cut to "Recently playe…" because "Clear history" shares the row (guess: `lib/ui/library.dart`); (3) on the stage, the "77" / "%" split, and the Piano subtitle is cut to "Goldberg Variations ·", so "Aria" is lost. Screenshots: `sonvella10/t11_*.png`. |
| M3 keyboard focus ring (Mac) | FAIL (Mac), partial | After one click in the Listen screen, Tab 1 draws a ring around the sleep-timer (moon) button, so the ring works. Problems: Tab 2 and 3 change nothing on screen, either because focus does not move or because those stops draw no ring. Tab 4 draws an empty rounded ring at the top left of the stage, above the artwork, where no control is visible. Tab 5 and 6 show no ring anywhere. Mixer sliders, Mute/Solo and the chips never showed a ring. Screenshots: `sonvella10/m3_tab1_timer_ring.png`, `sonvella10/m3_tab4_empty_ring.png`. Guess: invisible or offscreen focusable widgets in the stage (a hidden button or a collapsed panel), and the mixer controls are not in the focus order or have no focus decoration. |
| M14 window close | PASS | Platform behaviour, as agreed; not tested. |
| T45 widget play/timer | NOT RUN | Needs TestFlight on a real iPhone (owner). |

Suggested fix for the split: keep the level and "%" together, for example with a non-breaking space or one `Text` with `softWrap: false` and a FittedBox, in the Your mix rows.

## Real iPhone (owner), TestFlight 0.2.4 (10), 2026-11-30

**New bug: the rain stays silent after opening another entry.** Seen by the owner on a real iPhone.

Steps:
1. Open the first entry. Sound is fine.
2. Open a different entry.

Result: the rain shows as on in the mix, but nothing is heard. Pressing Mute and then Unmute on the rain brings it back.

**Likely cause** (from reading the code, not reproduced on the Mac):
- `lib/ui/stage.dart` ~839 ("Also here" → `EntryRow.onOpen`) calls `session.listenTo(entry.layer)`. That sets `_selectedLayer`, which is single-entry preview mode.
- In preview mode, `heardLevel(i)` in `lib/session.dart` ~544 returns 0 for every layer except the previewed one. So the rain (layer 0) is silenced, while the mixer still shows it on.
- `toggleMute` calls `selectMix()`, which clears `_selectedLayer`. That is why Mute/Unmute "fixes" it.
- `_selectedLayer = lastLayer` (~233) also restores preview mode at the next launch.

**Suggestion:** decide the intended behaviour.
- If opening an entry should keep the mix: do not set `_selectedLayer` from the stage "Also here" list.
- If preview is intended: show clearly that the other layers are paused, for example by dimming the rain row or showing a "Back to mix" chip. Do not show the rain as on while it is silent.

Retest on a real iPhone after the fix.

**Owner decision (2026-11-30): keep the mix.**
- Opening another entry from the stage must not silence the other layers. The rain keeps playing at its mix level.
- Do not restore single-entry preview at the next launch.
- Mute and Solo keep working as they do now.
- Please fix this in Dart and bump the build to 11 or later. The Mac will then build, upload, and have the owner retest on a real iPhone.

## Windows 2026-11-30: rain silent after opening another entry, fixed in Dart

Your reading was right (I had not found it from the Windows side). The owner decision is applied:
- `lib/session.dart`: opening an entry (stage "Also here", a library card, a widget) no longer plays that layer alone. Only a downloaded recording is heard alone (`_soloLayer`). `heardLevel`, the shelter filter and downloaded layers read `_soloLayer`; `_selectedLayer` now only says which entry the stage shows.
- The last entry is no longer restored as a preview at launch.
- Mute and Solo are unchanged.
- Test: `test/open_entry_gain_test.dart` opens each entry while playing and while stopped and checks every layer keeps its mix level (rain 0.77 by default). It fails on the old code (6 of 6).
- Please build as 0.2.4 (11) or later and have the owner retest on the iPhone: open the first entry, then another; the rain must stay heard.
- Still open from your T11 / M3 notes (small): "Other length (minutes)" cut in the timer sheet, "Recently played" cut by "Clear history", the "77 / %" split in the mix rows, the Piano subtitle cut, and the focus order in the stage. I will handle them next.

## Windows 2026-11-30 afternoon: T11 / P11 cut-offs and M3 focus order, fixed

- **T11 / P11 cut-offs** (`test/large_text_test.dart`, text scale 3.1 at 390 wide):
  - Mix rows: the level value grows with the text and stays on one line ("77%", never "77" then "%").
  - Sound detail under a strand ("Goldberg Variations · Aria"): up to 3 lines, then an ellipsis.
  - Library "Recently played · ..." beside "Clear history": up to 2 lines.
  - Sleep timer sheet: at large text the "Set" button goes under the field, so "Other length (minutes)" is whole.
- **M3 focus order** (`test/tab_order_test.dart` presses Tab 14 times on the stage at 1100, 515 and 390 wide; every stop must draw a ring on something visible, a text field shows its own border). The causes matched your guess:
  - The three sections (Library, Rituals, Settings) stay built offstage so they keep their state, and Offstage leaves their controls in the Tab order. Tab 1 to 3 were the three sleep-timer buttons drawn at the same place (one visible), and the next stops were the search field, chips and settings rows of the hidden sections, which is the "empty ring" and the stops that showed nothing. Only the shown section takes the focus now.
  - Under an open stage the pages take no Tab at all (the phone tab bar neither).
  - The whole-window focus that holds the shortcuts is no longer a Tab stop.
  - With the pages giving up the focus, it now returns to that shortcut holder, so Esc, Space and Cmd+1/2/3 keep working.
  - On the stage Tab now goes: sidebar (wide window), the stage's top buttons, Listen now, play, Reset levels, then Mute, Solo and the slider of each layer, scrolling them into view.
- Please make the next build (after the one with the rain fix) and retest T11, P11 and M3 (one click on the Listen screen, then Tab through: every press must move a visible ring).


## Mac 2026-11-30 15:20: build 12, the catalog was rejected (fixed by the Mac in the next commit)
- Library → Downloads showed "Downloads aren't available on this device". The log said `Sonvella content configuration: FormatException: Invalid pack mapping`.
- Cause: `ContentCatalog.parse` allowed only `[a-z0-9.]` in Apple pack ids. The generator writes hyphenated ids (`sonvella-nature-rain`), and App Store Connect needs them that way. All 50 packs failed, so downloads **and the Premium subscription sheet** were unreachable on Apple devices.
- Fix: allow `-` in the Apple id pattern (`lib/content/catalog.dart`) and use a hyphenated id in `test/content_delivery_test.dart`. That test passes.
- `test/scenes_test.dart` ("every scene slot is registered, and a registered file matches its hash") fails with or without this change, so it is a separate issue for Windows.
- Rebuilding as 0.2.4 (13).

## Mac 2026-11-30 21:15: subscription purchase (Xcode StoreKit Testing, My Mac Designed for iPad)
- **Library:** Downloads & Storage now shows: 50 collections, 983 recordings. The catalog fix 222ba7c works.
- **Subscription sheet:** shows Yearly $29.99 (Save 49%) and Monthly $4.99, with the renewal text, Terms and Privacy.
- **Buy Yearly:** StoreKit says "You're all set", but the app said "The store could not verify this subscription" and Premium stayed locked. There were two bugs, fixed in 9b516f3:
  1. **Pack ids:** `packId()` in AppleContentBridge.swift still rejected hyphenated pack ids (`^[a-z][a-z0-9.]{0,79}$`). Every status call threw BridgeError (console: `Sonvella pack states: PlatformException(store_content, BridgeError…)`).
  2. **Entitlement check:** `Transaction.currentEntitlements` was empty while `Transaction.all` held `sonvella_premium_yearly` (env=Xcode, expires 2027-11-30). `entitled()` now also checks `Transaction.latest(for:)` for each plan.
- **After the fix:** the Premium pack "Birds and Wildlife" shows Download instead of Unlock and downloads to "Offline". **PASS**
- **Build 14:** includes 9b516f3 and is uploaded.

## Windows 2026-12-01: scenes_test
- `test/scenes_test.dart` failed because D30 (29/11) released every artwork row (`status: delivered`) while the test still wanted `candidate`. It now accepts both; the file and hash checks are unchanged. Passes with Flutter 3.50.1.

## For Windows 2026-12-02: Drive sync on iPhone
Part of the 8-app Drive sync on iOS; full list in Handy-Suite `docs/IOS_MAC_FINDINGS.md` ("For Windows 2026-12-02: Google Drive sync on iPhone and iPad"). For Sonvella: `lib/sync/drive_sync.dart`, `drive_sync_tile.dart` and `drive_folder.dart` need the Android-only gate opened (I could not find the platform check by grep, please locate it), and the iOS client id `1001...` must be checked in its Cloud project (bundle `studio.sonvella.sonvella`).

## Mac 2026-12-02: Drive sync pre-test (Simulator) and `authorize()` scope fix

Built with Flutter 3.50.1 (`flutter build ios --simulator`). Screenshots: `~/Documents/IOS_TEST_RESULTS/sync_20261202/`.

- **`GoogleDriveAuth.authorize()` fix (`lib/sync/drive_folder.dart`):** verifies `authorizationForScopes([scope]) != null` after `authorizeScopes([scope])`, retrying once and throwing `DriveException(DriveFailure.canceled)` if still missing (`dart analyze` clean).
- **iPhone 18 Pro Max simulator:** Settings ▸ Backup & sync ▸ **Connect Google Drive** authorized and completed: **`Last synced 8:53 PM.`** with `Sync now` / `Disconnect`. **PASS (sim → Drive).**
- **iPad Pro 13-inch (M5) simulator:** wide sidebar + two-column Settings + mini player render cleanly. **PASS (iPad 13" sim).**
- **Still NOT RUN on physical iPhone:** real Sandbox monthly/yearly subscription purchase + restore + asset pack download.
