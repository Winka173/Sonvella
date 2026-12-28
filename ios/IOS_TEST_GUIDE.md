# Sonvella: iOS, iPad and Mac test guide

Written 2026-11-29 on Windows from the Android test docs (`docs/FULL_TEST_0.2.3.md`, `docs/FULL_TEST_2026-11-28.md`, `docs/TEST_REPORT.md`; the player-widget device tests already exist in `ios/MAC_AGENT_SUBMIT.md` > 'Player widgets: your steps on the Mac' > step 3). **Nothing in this guide has been run.** Every result cell is empty on purpose: fill it only after running the case on the device named in the column.

| | |
| --- | --- |
| Date tested | |
| Build tested (version and build number) | |
| Tester | |
| iPhone (model, iOS) | |
| iPad (model, iPadOS; or iPad Pro 13-inch (M4) simulator) | |
| MacBook (chip, macOS) | |
| Status | Coded, simulator-tested and device-tested are different statuses: a simulator run is not a device run. |

Scope (owner, 29/11/2026): iPhone, iPad and the Mac App Store. The Mac gets the same iOS build as an iPhone and iPad app on Apple Silicon Macs (Mac (Designed for iPad)); there is no native macOS build.

## 1. Setup

- **Devices:** a real iPhone; a real iPad (if there is none, use the iPad Pro 13-inch (M4) simulator: TestFlight, Sandbox purchases and anything that needs real hardware are then N/A on iPad and the cell says why); an Apple Silicon MacBook.
- **Install:** the same TestFlight build on each device (TestFlight on iPhone and iPad, TestFlight for Mac on the MacBook). Write the build number at the top.
- **Sandbox tester:** Settings > App Store > Sandbox Account on iPhone and iPad; on the Mac App Store > Settings. If there is none, the owner creates one in App Store Connect > Users and Access > Sandbox. Never type a password for the owner. TestFlight purchases run in the sandbox and are not charged.
- **Google account for Drive sync:** one test Google account, signed in by the owner on each device (the consent screens are the owner's). Use the same account on two devices for the merge cases.
- **Player widgets:** the device tests for the Home Screen and Lock Screen widgets, the Live Activity, force-quit playback and Now Playing are listed in `ios/MAC_AGENT_SUBMIT.md` (section 'Player widgets: your steps on the Mac', step 3). Run them on a real iPhone and record results in `docs/TEST_REPORT.md` as that brief says; this guide links to them instead of copying them.
- **Packs:** Background Assets Apple-hosted packs must be uploaded and processed before pack download cases can run (see the brief). Free pack: Nature Essentials I (about 127 MB).
- **Test data:** a fresh install for the first-run cases; keep one device with realistic data (a saved mix with 4 downloaded recordings, a favourite, a ritual, one premium pack downloaded) for the rest.
- **Shots:** save a screenshot of every failure in `ios/test-shots/` beside this guide (git-ignored if large) or list its path in the cell.

## 2. Cases (iPhone, iPad, Mac)

Run each case on all three devices unless the Steps say otherwise. The Android case id is in brackets where there is one. Cells: PASS, FAIL (+ one-line cause) or N/A (+ why).

| ID | Area | Steps | Expected | iPhone | iPad | Mac |
| --- | --- | --- | --- | --- | --- | --- |
| T1 | First run | Fresh install from TestFlight, open, go through the first-run guide (or note that there is none), reach the main screen. Sonvella has no onboarding: it opens on the Listen stage with Rain Observatory (Android case 1). | No crash; no permission prompt before the feature that needs it; the guide can be skipped or finished. |  |  |  |
| T2 | Paywall | Open the paywall as a Free user. | Monthly and yearly store prices shown (yearly preselected), savings computed from the two store prices, renewal and cancellation text, Terms and Privacy links, Restore. |  |  |  |
| T3 | Subscribe (monthly) | Buy `sonvella_premium_monthly` with the Sandbox account. Sandbox renews fast (1 month = 5 minutes, at most 6 renewals; 1 year = 1 hour). | Premium unlocks at once; premium packs download and play; a sandbox renewal keeps Premium. |  |  |  |
| T4 | Subscribe (yearly) | With a Sandbox state that has no active subscription, buy `sonvella_premium_yearly`. | Counts as Premium the same way; the price on the button is the store price. |  |  |  |
| T5 | Subscribe: cancel the sheet | Start a purchase and cancel the payment sheet. | Nothing is charged; the price stays on the button; still locked. |  |  |  |
| T6 | Restore and expiry | Delete and reinstall, press Restore; then let the Sandbox subscription expire. | Restore brings Premium back; after expiry premium content shows 'Needs Premium' again and free content keeps working. Refund re-lock: N/A on TestFlight. |  |  |  |
| T7 | Drive sync sign-in and out | Settings > Backup & sync: turn on Google Drive, sign in with the test Google account (owner types the password), allow, come back. Cancel the Google sheet once. Then turn sync off. | Google's page opens in a sheet and returns to the app; status 'Synced' with a time; cancelling leaves sync off with a clear message; turning off keeps local data and stops uploads. |  |  |  |
| T8 | Drive: two-device merge | Device A: add data, Sync now. Device B (same Google account, another of iPhone / iPad / Mac): turn on sync. Edit different things on both while offline, sync both. Delete one item on B, sync A. | B gets all of A's data on the first sync; both end with both edits, nothing lost; the deleted item is gone (or in Trash) on A as the app documents. |  |  |  |
| T9 | Airplane mode | Turn on Airplane mode, cold-start the app, use the main feature, turn it off. | The app opens and works offline; nothing hangs waiting for the network; online features recover afterwards. |  |  |  |
| T10 | Killed in the background | Leave a half-typed text or an open item, swipe the app away in the app switcher (and once let iOS evict it by opening heavy apps), reopen. | Data kept; the app reopens on the same screen or Home without losing typed text. |  |  |  |
| T11 | Largest Dynamic Type | Settings > Accessibility > Display & Text Size > Larger Text > Larger Accessibility Sizes at the maximum; open the main screens, Settings and the Pro page. | No cut words, no overlap, buttons reachable (scrolling is fine). |  |  |  |
| T12 | Dark mode | Switch the device to Dark and back to Light while the app is open. | Every screen follows without a restart and stays readable (this app is dark only: nothing changes, and that is expected). |  |  |  |
| T13 | VoiceOver smoke | Turn VoiceOver on, swipe through the main screen and the Pro page. | Every button and chip has a spoken label, the order is logical, the main action can be done. |  |  |  |
| T14 | Language: Vietnamese | Set the device language to Tiếng Việt (or Settings > Apps > the app > Language). | All visible text is Vietnamese with full diacritics; no English leftovers; nothing clipped. |  |  |  |
| T15 | Language: English | Switch to English. | Same check; dates and numbers follow the region. |  |  |  |
| T16 | Language: Arabic (RTL) | Switch to Arabic. | Layout mirrors (chevrons, lists, sheets), no clipped text, numbers readable; or a clean fallback to English. |  |  |  |
| T17 | Language: Japanese | Switch to Japanese (the app may fall back to English: record which). | Text shown or a clean fallback; no clipped text, no tofu squares. |  |  |  |
| T18 | Bundled playback | Listen now on the Listen stage (Rain Observatory); session shows playing (Android 1, 2). | Sound plays; the Silent switch does not mute playback on iPhone (it is an audio app). |  |  |  |
| T19 | Background playback | Press Home for 20 s, lock the screen for 20 s (Android 4, 6). | Playing throughout. |  |  |  |
| T20 | Lock-screen Now Playing | Lock while playing: artwork, title, play/pause, '- n min left' while a sleep timer runs; Control Center; AirPods and headset buttons (Android 3, 7, 7b). | Controls work and show the cover; the media session is not stuck. |  |  |  |
| T21 | Audio focus | Play audio in Safari or Music over Sonvella; receive a phone call or a FaceTime call; Siri; an alarm (Android 8). | Sonvella pauses and offers to resume after; no stuck audio. |  |  |  |
| T22 | Headphones unplugged | Unplug wired or disconnect Bluetooth headphones while playing (Android 9, not run on Android). | Playback pauses. |  |  |  |
| T23 | Sleep timer | Open the sheet (15/30/45/60/90 and a custom length); a 1 minute timer (Android 5). | Countdown in the top bar; fades about 20 s; paused at about 60 s; Live Activity per the widget steps. |  |  |  |
| T24 | Mixer | Add layers, mute, move faders (Android 4). | Mute strikes the level through; faders change the level. |  |  |  |
| T25 | Library covers | Library shelf shows covers for all pack rows and Downloads cards (Android 6, 10). | 50 covers on the right packs. |  |  |  |
| T26 | Free pack download | Download Nature Essentials I: dialog with sizes and free space, progress, Available offline (Android 7, 11). | About 127 MB; offline when done; plays from the pack file (Background Assets). |  |  |  |
| T27 | Cancel and kill during download | Cancel at about 25%; start again; force-quit during a download and reopen (Android 12, 14). | 'Download cancelled' then Download again; reopened app resumes or shows Available offline. |  |  |  |
| T28 | Network and disk during download | Switch Airplane mode on and off during a download; fill the disk (or small free space) before downloading (Android 15, 16). | Clear message, retry works; low disk says storage, not 'connection'. |  |  |  |
| T29 | Remove and re-download | Remove a collection and download it again (Android 17). | Back to Download; then Available offline. |  |  |  |
| T30 | Downloaded recordings in mixes | Play a downloaded recording and leave Downloads; four in the mixer then a fifth ('The mix is full'); save a mix and favourite it; remove the pack while the mix plays; reopen the mix; download again (Android K14, 8 to 13). | Keeps playing; fifth refused; mix saved; removal does not crash; reopened mix says 'Download it again' per layer; layers come back. |  |  |  |
| T31 | Kill and reopen | Force-quit and reopen (Android 14). | Mixes and downloads kept. |  |  |  |
| T32 | Rituals | Focus runs its clock; Journey 'The approach' then End journey (Android 15). | Clock counts; ending returns to the previous mix still playing. |  |  |  |
| T33 | Premium pack locked | Free: tap Download on a premium pack (Android 16, 18). | A visible 'An active subscription is required' message (also as a snack bar). |  |  |  |
| T34 | Restore with nothing | Restore as Free with no subscription (Android 21). | 'No active subscription was found'. |  |  |  |
| T35 | Premium downloads | As Premium download a premium pack, play a recording in a mix (Android 18). | Downloads and plays. |  |  |  |
| T36 | Drive: device account | Backup & sync > connect; the first sync must not wipe mixes or favourites made before connecting (Android 22, 21 fix). | 'Last synced <time>'; local items still present. |  |  |  |
| T37 | Drive: two devices | Two devices on one Drive; reinstall and reconnect; connect failure shows 'Could not connect to Google Drive' (Android 27, sync audit). | Never empties another device; clear error on failure. |  |  |  |
| T38 | Settings | Language, Backup & sync, Downloads & Storage, About 'Version <current>' (Android 22). | About version equals the TestFlight version. |  |  |  |
| T39 | Data deletion | The app has no Delete all data row: remove via Settings > General > iPhone Storage > Delete App. | Android case 24 is N/A; record if iOS offers anything else. |  |  |  |
| T40 | Locales | Vietnamese Settings, Library and Downloads incl. pack names; another language falls back to English (Android 23, 25, 26). | Vietnamese complete; fallback clean. |  |  |  |
| T41 | Dark only | Change the device theme (Android 27). | App stays dark (by design). |  |  |  |
| T42 | Phone and tablet sizes | Bottom bar and stacked stage on iPhone; rail on iPad (Android 28, 29). | Right layout per size. |  |  |  |
| T43 | Low Power Mode and thermals | Play a long session with Low Power Mode on. | Audio keeps going; no stutter. |  |  |  |
| T44 | Overnight playback | Play a bed for several hours with the screen locked on a charger. | No gap, no crash. |  |  |  |
| T45 | Player widgets (link) | Run `ios/MAC_AGENT_SUBMIT.md` > Player widgets > step 3 on a real iPhone: Home Screen small and medium, Lock Screen circular, rectangular, inline, force-quit then tap play, Live Activity, Now Playing, dark/light, Dynamic Type, VoiceOver. | Per that brief; record results in `docs/TEST_REPORT.md` and mark the iPhone cell here. |  |  |  |
| T46 | Background Assets path (K11) | Download one free pack and play a long bed and a music track from it (`docs/KNOWN_LIMITATIONS.md` K11). | Plays; `AssetPackManager.url(for:)` works. |  |  |  |

## 3. iPad-specific cases

| ID | Area | Steps | Expected | iPad |
| --- | --- | --- | --- | --- |
| P1 | Rotation | Hold the iPad in portrait, landscape left, landscape right and upside-down portrait on the main screen and with one item or editor open. | Portrait and landscape: rail on the left in landscape, stacked stage in portrait; playback keeps playing while rotating (Android case 24). |  |
| P2 | Layout uses the width | Open the main screens in landscape full screen. | Side rail with the stage and the mixer beside it (Android case 28); Library and Downloads fill the width. |  |
| P3 | Split View 1/3, 1/2, 2/3 | Open Safari or Notes beside the app; drag the divider to 1/3, 1/2 and 2/3 for the app, on both sides. | The app re-flows at every width (compact layout when narrow); nothing clipped or overlapping; state kept while resizing. |  |
| P4 | Slide Over | Open the app as a Slide Over window over another app, use the main feature, swipe it away and back. | Works at the narrow width; no crash; state kept. |  |
| P5 | Stage Manager | Turn on Stage Manager (iPad that supports it) and resize the app window freely, small and large. | Layout follows the window; no clipped controls. If the iPad has no Stage Manager write N/A. |  |
| P6 | Hardware keyboard | Hardware keyboard: Space plays and pauses if the app maps it; Tab and arrows move focus; Return activates. Record which keys work. | Shortcuts work with Cmd; focus is visible; typing goes into the focused field. |  |
| P7 | Pointer | With a mouse or trackpad: hover over buttons, rows and cards; right-click (two-finger click) an item. | Hover highlights show; right-click opens the same menu as long-press; no hover-only action. |  |
| P8 | Drag and drop | Drag to reorder layers or favourites if the app offers it. | Works with finger and pointer; the drop target highlights; the result is saved. If the app has none write N/A. |  |
| P9 | Keyboard and bars | Type in a field with the on-screen keyboard and with the floating/split keyboard; trigger an Undo bar. | The field stays visible above the keyboard; the Undo bar sits above the keyboard. |  |
| P10 | Widgets on iPad | Add the Sonvella widgets (small and medium; Lock Screen accessory on iPad where offered) and run the widget steps in `MAC_AGENT_SUBMIT.md`. | Widgets add to the iPad Home Screen (iPadOS 17+) in every size offered, draw real data and open the right screen. |  |
| P11 | Largest Dynamic Type on iPad | Largest accessibility text size, landscape and portrait. | No cut words; every pane usable. |  |
| P12 | Multitasking return | Switch to another app and back several times, use the app switcher, return after 10 minutes. | State kept; no blank screen. |  |
| P13 | Audio on iPad routes | Connect AirPods or another Bluetooth output, then unplug or disconnect it while playing. | Playback pauses when the route disappears (headphones unplugged) and resumes on user action. |  |

## 4. Mac (Designed for iPad) cases

| ID | Area | Steps | Expected | Mac |
| --- | --- | --- | --- | --- |
| M1 | Install and launch | Install from TestFlight for Mac on the Apple Silicon MacBook, open it. In Xcode, Target > General > Supported Destinations lists 'Mac (Designed for iPad)'. | Opens in a window with the iPad layout, no crash; the destination is listed; the build number matches the iPhone and iPad builds. |  |
| M2 | Window resize | Drag the window to its smallest size, then large, then enter full screen (green button) and leave it. | Layout follows the width; no clipped controls; state kept while resizing; the minimum size is usable. |  |
| M3 | Keyboard and trackpad | Scroll with two fingers, click and drag, right-click items, Tab through controls, type in text fields, Cmd C / V / Z. | Scrolling and dragging feel right; context menus open; focus ring shows; text editing and undo work; no stuck gestures. |  |
| M4 | Keyboard shortcuts | Space (play/pause) if mapped, Tab and arrows, Return, media keys (F7 to F9) for play/pause and next. | Each shortcut works with Cmd (not only Ctrl) or the gap is recorded as an iOS bug. |  |
| M5 | Sandbox subscription on Mac | App Store > Settings: Sandbox account. Subscribe, cancel one attempt, then Restore. | Payment sheet works on Mac; Premium unlocks; cancel leaves the price; Restore works. |  |
| M6 | Google sign-in sheet | Settings > Backup & sync: turn on Google Drive on the Mac. | Google's sheet or browser opens, consent works, control returns to the app, status 'Synced'; the two-device merge with the iPhone works. |  |
| M7 | Camera and photos | Sonvella has no camera or photo features: confirm none is requested. | Record exactly what the Mac does: works, a clear 'not available on Mac' message, or a crash (crash = FAIL). Permission prompts use the app's own purpose strings. |  |
| M8 | Widgets | Open the macOS widget gallery (Notification Center > Edit Widgets) and look for the app. | Record what macOS offers: widgets listed and working, or not offered (N/A). Not offered is acceptable for a Designed-for-iPad app; it is not a failure. |  |
| M9 | Notifications | Sonvella posts no reminders: check that it asks for no notification permission and shows Now Playing in Notification Center / Control Center. | Permission prompt at first use; the notification arrives with the app closed; clicking it opens the right place; the Notification Center row is readable. |  |
| M10 | Quit and reopen | Cmd Q while a screen is open (and once only close the window), reopen from Launchpad. | State kept; no duplicate window. |  |
| M11 | Appearance and language | Switch macOS between Light and Dark; change the app language in System Settings > General > Language & Region > Applications. | Follows the system appearance (dark only app: unchanged); language changes after relaunch. |  |
| M12 | VoiceOver smoke | Cmd F5 to turn VoiceOver on, move through the main screen. | Labels are spoken, focus order is logical. |  |
| M13 | Offline | Turn Wi-Fi off, relaunch the app, use the main feature. | Works offline like on iPhone. |  |
| M14 | Audio on Mac | Play a bed and a pack recording; change the output device in Control Center; use the keyboard media keys. | Sound plays on the chosen device; media keys control it; audio continues in the background with the window closed. |  |

## 5. Recording results

- Fill the date and build number at the top. Fill each cell with PASS, FAIL (+ one-line cause) or N/A (+ why). Never write PASS without running the case on that device.
- Failure screenshots go in `ios/test-shots/` or are listed by path in the cell.
- Commit the filled guide.

## 6. When a case fails

- Record it in the cell.
- Fix **only iOS-native code** (Swift, plist, entitlements) on the Mac, commit, bump the build number and re-run the failed cases plus a smoke pass (first run, purchase, the main feature, one widget or share case).
- Dart or app-logic bugs are not fixed on the Mac: write the bug (id, device, steps, expected, actual) in the table below and hand it to the owner or the Windows session.

## 7. Bugs found

| Bug id | Device | Steps | Expected | Actual |
| --- | --- | --- | --- | --- |
|  |  |  |  |  |
