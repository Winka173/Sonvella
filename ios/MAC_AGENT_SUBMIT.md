# Sonvella: build and upload to the App Store (brief for the Mac agent)

Everything that can be done without a Mac was done on Windows on 2026-11-28 (list below). Your job is
only: build, upload, test on a real iPhone, select the build, Add for Review. The owner signs in
to Apple and Google; you never type passwords or 2FA codes, never commit secrets, never press
Release (the version is set to manual release; the owner releases after approval).

| | |
|---|---|
| App Store Connect app | Sonvella, Apple ID `6839960742` |
| Version | **0.2.4** (the App Store Connect record still says 0.2.1: rename it to 0.2.4 on the version page before selecting the build) (App Store Connect version = pubspec `version:` before the `+`) |
| Bundle ID | `studio.sonvella.sonvella`, team `69TBX2U2XS`, automatic signing |
| Subscription | `sonvella_premium_monthly`, Auto-Renewable Subscription, 1 month, group "Sonvella Premium" (22629047), Apple ID `6839962860` |
| Subscription (yearly, **to create**) | `sonvella_premium_yearly`, Auto-Renewable Subscription, 1 year, same group "Sonvella Premium"; US$29.99, Vietnam 599.000đ. The app (29 November 2026) offers it preselected and counts either product as Premium |
| Repo | `Sonvella`, app folder `.` |
| Devices | iPhone, iPad (device family 1,2 since 29/11/2026) and Mac App Store (Designed for iPad, Apple Silicon) |

## Already done on Windows (2026-11-28)

### Repo and Xcode project
- [x] `ITSAppUsesNonExemptEncryption` = false in `ios/Runner/Info.plist` (verified).
- [x] Purpose strings: none needed (audio playback only; `UIBackgroundModes` = audio) (verified).
- [x] Versions: `CFBundleShortVersionString` / `CFBundleVersion` come from `FLUTTER_BUILD_NAME` / `FLUTTER_BUILD_NUMBER` in Runner and, through the configure script, in StoreDownloader, so they always match (fixed).
- [x] Privacy manifest: Runner has `PrivacyInfo.xcprivacy` in Copy Bundle Resources (UserDefaults CA92.1, file timestamp C617.1).
- [x] Signing: every target and configuration has `DEVELOPMENT_TEAM = 69TBX2U2XS` and `CODE_SIGN_STYLE = Automatic`; bundle id `studio.sonvella.sonvella`.
- [x] Extensions: `studio.sonvella.sonvella.StoreDownloader` (Background Assets downloader, added on the Mac by `tools/project/configure_apple_store.rb`).
- [x] Entitlements: the configure script adds App Group `group.studio.sonvella.sonvella.content` to Runner and StoreDownloader.
- [x] Google Sign-In: `GIDClientID` and the reversed client id URL scheme are in Info.plist (verified).
- [x] App icon 1024x1024 is RGB without alpha (checked with Pillow).
- [x] Fixed in commit f4c5e82 (team 69TBX2U2XS and automatic signing on Runner; the downloader takes the app's version and build number) and 48d2eb0 (the subscription sheet no longer names Google Play on iOS, 2.3.10).

### Apple Developer portal
- [x] App IDs registered: `studio.sonvella.sonvella`, `studio.sonvella.sonvella.StoreDownloader`.
- [x] App Group `group.studio.sonvella.sonvella.content` registered (the Background Assets group the configure script expects).

### App Store Connect
- [x] Version record renamed **1.0 → 0.2.1** (pubspec 0.2.1+5); release set to **Manually release this version**.
- [x] Localizations: Vietnamese (primary) and **English (U.S.)** added. en-US name / subtitle: "Sonvella: Sleep & Focus Sounds" / "Rain, nature and calm, offline" (vi: "Sonvella" / "Âm thanh để ngủ và tập trung").
- [x] Descriptions vi and en-US rewritten for iOS (3.1.2): no Google Play; a SUBSCRIPTION block (1 month, auto-renews, charged to the Apple Account, cancel 24 h before renewal in Settings > your name > Subscriptions) and links: Terms of Use (EULA) https://www.apple.com/legal/internet-services/itunes/dev/stdeula/, Terms of Service and Privacy Policy on GitHub. License Agreement stays Apple's standard EULA.
- [x] Support URL https://winka.top/vi/support/ and /en/support/; Marketing URL https://winka.top/vi/ and /en/ (Sonvella has no page on winka.top yet).
- [x] Privacy Policy URL (vi and en-US): https://github.com/Winka173/Sonvella/blob/main/docs/PRIVACY_POLICY.md (HTTP 200). App Privacy (Other User Content, not linked, no tracking) published 2026-11-28, unchanged.
- [x] Category: Music (secondary Health & Fitness). **Content Rights set today**: contains third-party content, rights held (it was not set). Copyright "2026 Winka Studio".
- [x] Age rating: **9+** (wellness topics; answered 2026-11-27).
- [x] Price: Free ($0.00, 175 countries, checked).
- [x] Subscription group: **en-US group display name added** ("Sonvella Premium", app name Sonvella) next to vi.
- [x] `sonvella_premium_monthly`: en-US name/description added ("Sonvella Premium" / "Every sound pack, offline listening") next to vi; **review screenshot uploaded** (1206x2622, the subscription sheet with price and terms); review notes added; prices set for 175 countries (amount set 2026-11-27: US$4.99); status Prepare for Submission.
- [x] App Review Information: sign-in off; contact Quoc Nguyen, phone fixed to +84916215700, apps.winka.studio@gmail.com; **Notes for Review added** (were empty).
- [x] Screenshots rendered today from the app's real screens (Flutter test harness, Flutter 3.50.1, real Apple pack catalog): **iPhone 6.3" 1206x2622: vi 6, en-US 6** (stage, mixer, sleep timer, library, rituals, settings); **iPad 13" 2064x2752: vi 5, en-US 5** (Sonvella runs on iPad).

## Already done on Windows (2026-11-29): player widgets

Coded on Windows, **never compiled**: Xcode must build it before anything else (owner requirement: player widgets on the home screen and the lock screen; contract in `docs/UX_REDESIGN.md` §12).

- [x] Extension target **SonvellaWidgets** (`ios/SonvellaWidgets/`, bundle id `studio.sonvella.sonvella.SonvellaWidgets`, iOS 17.0, team `69TBX2U2XS`, automatic signing) added by `ruby tools/project/add_ios_widgets.rb` (idempotent; its pbxproj output is committed). Embedded by "Embed Foundation Extensions", placed before Flutter's "Thin Binary" to avoid the build cycle. Debug, Release and Profile take Flutter's `Generated.xcconfig`, so the extension carries the app's version and build number.
- [x] Widgets (`SonvellaWidgets.swift`): `systemSmall`, `systemMedium`, `accessoryCircular`, `accessoryRectangular`, `accessoryInline`, plus the sleep-timer **Live Activity** (lock screen and Dynamic Island) in the same bundle. Countdown and ring are `Text(timerInterval:)` / `ProgressView(timerInterval:)`, so no per-second reloads. Spectral Light is bundled into the extension from `assets/fonts` (`UIAppFonts`).
- [x] **App Intents** (`PlayerIntents.swift`, compiled into Runner and the extension): `TogglePlaybackIntent`, `StartMixIntent(pick:)`, `SleepTimerIntent(minutes:)`, all `AudioPlaybackIntent`, so they run in the app's process. Each queues its action in the App Group and posts the Darwin notification `studio.sonvella.widget.action`.
- [x] **App Group shared state** (`PlayerWidgetShared.swift`): the app writes `widget.state` (JSON from `lib/player_widgets.dart`) and the cover PNG (`widget/cover-*.png`) into `group.studio.sonvella.sonvella.content` (the group already registered for Background Assets); taps go to `widget.actions` (max 8).
- [x] Runner: `PlayerWidgetBridge.swift` (channel `studio.sonvella/player-widgets`: update / cover / take; reloads the timelines; starts, updates and ends the Live Activity; Darwin notification → `wake`), installed in `AppDelegate.didInitializeImplicitFlutterEngine`. `Runner/Runner.entitlements` (App Group) on all three configurations; `configure_apple_store.rb` keeps it when it writes `StoreHosted/Runner-*.entitlements`. `NSSupportsLiveActivities` = true in `Runner/Info.plist`.
- [x] Lock-screen Now Playing: the media item carries the cover file as artwork and "· n min left" in the artist line while a sleep timer runs (shared Dart code, verified on Android).

### Player widgets: your steps on the Mac

1. **Apple Developer** (owner signed in, or Xcode automatic signing does it): register App ID `studio.sonvella.sonvella.SonvellaWidgets` and enable App Groups on it with `group.studio.sonvella.sonvella.content`; make sure the Runner App ID also has that group. No new capability is needed for Live Activities.
2. **Build**: `open ios/Runner.xcworkspace`, select the SonvellaWidgets target > Signing & Capabilities, team `69TBX2U2XS`, automatic. Build Runner for a device. Fix any Swift error against the Xcode 26 SDK without changing behaviour (the code was written without a compiler), then commit. Then the normal `flutter build ipa` of step 3 below.
3. **Device tests on a real iPhone** (record results in `docs/TEST_REPORT.md`):
   - Home screen: add Sonvella small and medium. Before any playback both show "Nothing playing / Tap to open"; after playing, the cover, title and detail. The pill plays and pauses **without opening the app**; the three quick-start tiles start that mix; 15 / 30 / 60 set the timer (ring around the moon and "Sleeps in mm:ss" count down live); Off cancels it.
   - Lock screen: add circular, rectangular and inline. Play/pause from the circular and rectangular ones; the ring and the countdown move; inline shows "Title · mm:ss".
   - **Force-quit** the app (swipe it away), then tap play on a widget: sound must start without opening the app. If nothing plays until the app is opened (iOS launched the app without a scene, so Flutter did not start), note it in `docs/KNOWN_LIMITATIONS.md`; the queued tap then runs on the next launch.
   - Live Activity: set a 15 min timer while playing: the countdown appears on the lock screen and in the Dynamic Island; pausing or the timer ending removes it.
   - Now Playing on the lock screen: artwork, title, "· n min left" while a timer runs; play/pause works.
   - Dark and light mode, largest Dynamic Type, VoiceOver labels ("Play Rain Observatory", "Set sleep timer to 30 min").

## Still for the Mac / owner
- **Yearly plan** (no App Store Connect API key is set up on the Windows machine, so it is not created yet). In App Store Connect > Apps > Sonvella > Monetization > Subscriptions > group "Sonvella Premium" > **+**:
  1. Reference name "Sonvella Premium Yearly", product id **`sonvella_premium_yearly`** (exactly; `ios/Runner/AppleContentBridge.swift` asks for it), Create.
  2. Subscription Duration **1 year**. Availability: all 175 countries, like the monthly one.
  3. Subscription Prices: base country United States **US$29.99**; then Vietnam > edit > **599.000đ** (keep Apple's conversion for the other countries, or match the Play price list).
  4. Localizations: vi "Sonvella Premium (năm)" / "Mọi gói âm thanh, nghe ngoại tuyến"; en-US "Sonvella Premium (yearly)" / "Every sound pack, offline listening".
  5. Review Information: screenshot of the subscription sheet showing both plans (yearly chosen, "Save 49%"), notes "Same content as the monthly plan, billed yearly."
  6. Keep the group's level order: yearly and monthly on the **same level** (equal access), so a switch is a crossgrade.
  7. On the version page (step 6 below) add **both** `sonvella_premium_monthly` and `sonvella_premium_yearly`.
  8. Description SUBSCRIPTION block (vi and en-US): "1 month or 1 year, auto-renews" in place of "1 month"; Notes for Review: "the Sonvella Premium monthly or yearly auto-renewable subscription".
  9. Sandbox check: the sheet lists Yearly first with its saving computed from the two store prices; buying Yearly unlocks a premium pack; Restore Purchases finds it.
- **K11**: the `path` call in `ios/Runner/AppleContentBridge.swift` has never been compiled; it is checked in step 5.
- **Background Assets** needs the Mac: build the Apple pack archives (`xcrun ba-package`), run `configure_apple_store.rb`, upload the `.aar` packs, check them in App Store Connect (`docs/STORE_CONTENT_SETUP.md`, Apple-hosted steps 1-4). The App Group and both App IDs already exist.
- Audio files are not in git. They are on the owner's USB disk (macOS mounts it read-only at `/Volumes/Windows 11/IOS_deploy/`): `distribution/` (983 files, 5.34 GB, the 50 pack sources, from `D:\Sonvella-content\content\distribution\`) and `audio/` (8 files, 134 MB, from `D:\Sonvella-content\assets\audio\`). `Sonvella Audio Raw/content/` holds the raw sources (`content/sources/`, `content/provenance/`); release validation (`tools/audio/validate.py`, `check_digest` on each `originalFile`) needs them. Its `content/sources/catalog-intake/opengameart/` is corrupt on the disk (29/11), so that folder comes from `sonvella-sources-opengameart.zip` instead (816 files, from `D:\Sonvella-content\content\sources\catalog-intake\opengameart\`; paths inside start with `content/`). `monetization.example.json` is not needed.
- The macOS platform record (1.0) in the same app is empty; it is separate and does not block the iOS submission.
- Optional: a Sonvella page on winka.top (support/marketing/privacy URLs could then move there).

## Your steps on the Mac

1. **Pull and prepare.**
   - Flutter **3.50.1** (Sonvella needs Dart 3.14), Xcode 26+, CocoaPods, the `xcodeproj` gem. Repo `Sonvella`, branch `main`, `git pull`. Follow `AGENTS.md`.
   - Audio is not in git: from the repo root, `mkdir -p content/distribution assets/audio && rsync -a "/Volumes/Windows 11/IOS_deploy/distribution/" content/distribution/ && rsync -a "/Volumes/Windows 11/IOS_deploy/audio/" assets/audio/`, then check `find content/distribution -type f | wc -l` = 983. Raw sources: `rsync -a --exclude 'catalog-intake/opengameart/' "/Volumes/Windows 11/IOS_deploy/Sonvella Audio Raw/content/" content/ && unzip -oq "/Volumes/Windows 11/IOS_deploy/sonvella-sources-opengameart.zip" -d .`, then check `find content/sources/catalog-intake/opengameart -type f | wc -l` = 816. Fonts and artwork are in git.
2. **Xcode account.** The owner adds the developer Apple ID in Xcode > Settings > Accounts (team
   Quoc Nguyen, `69TBX2U2XS`). Automatic signing then creates certificates and profiles by itself.
3. **Build** with a build number higher than any build already in App Store Connect > TestFlight
   for this app (first upload: use the pubspec build number, `0.2.4+8` gives `8`):

   ```sh
   cd <Sonvella repo>
   python3 tools/audio/content_release.py --auto --apple-archives   # or --plan <reviewed plan>; prints <plan-dir> under build/store-content
   ruby tools/project/configure_apple_store.rb ios <plan-dir> group.studio.sonvella.sonvella.content   # once; do not commit its output
   python3 tools/project/build.py ios --store-plan <plan-dir>        # runs the asset and credits gates
   flutter build ipa --release --obfuscate --split-debug-info=build/symbols --build-number=<N>
   ```

   If signing fails once: `open ios/Runner.xcworkspace`, select each target > Signing & Capabilities,
   tick "Automatically manage signing", team `69TBX2U2XS`, build again. Do not change bundle ids.
4. **Upload**: Transporter (owner signed in) > drag `build/ios/ipa/*.ipa` > Deliver, or Xcode >
   Organizer > Distribute App > App Store Connect. Wait until TestFlight shows the build as
   processed (5 to 30 min); read any ITMS email and fix the cause before going on.
   Then upload the `.aar` packs from <plan-dir> with Transporter and wait until App Store Connect shows them processed (`docs/STORE_CONTENT_SETUP.md`, Apple-hosted step 4).
5. **TestFlight smoke test on a real iPhone** (2.1 crashes are the top rejection):
   - Fresh install, open, finish the first-run guide, use the main feature end to end.
   - Airplane mode: the app still opens and works.
   - Buy the subscription with a Sandbox account (Settings > App Store > Sandbox Account), delete and reinstall, **Restore Purchases** brings it back.
   - Settings > Backup & sync > connect Google: Google's page opens and returns to the app; disconnect works.
   - Largest Dynamic Type and dark mode: nothing cut off.
   - Lock the screen while a sound plays: audio continues; Now Playing controls work.
   - K11 (`docs/KNOWN_LIMITATIONS.md`): download one free pack and play a long bed and a music track from it. If the `path` call in `ios/Runner/AppleContentBridge.swift` (`AssetPackManager.url(for:)`) does not compile, fix it against the Xcode 26 SDK keeping the size check, commit, rebuild.
   - Full device test: run `IOS_TEST_GUIDE.md` on iPhone, iPad and Mac before Add for Review.
6. **Version page** (0.2.4): Build > select build `<N>`; In-App Purchases and Subscriptions >
   add `sonvella_premium_monthly` and `sonvella_premium_yearly`. If asked about encryption: "None of the algorithms mentioned above" (the
   plist already says no non-exempt encryption).
6a. **Mac App Store**: App Store Connect > the app > Pricing and Availability > iPhone and iPad Apps on Apple Silicon Macs > make it available. After the build is processed, check in Xcode (Target > General > Supported Destinations) and in App Store Connect that "Mac (Designed for iPad)" is listed. There is no native macOS build; the Mac gets this iOS build. The `macos/` folder and the empty macOS platform record (1.0) in this app are not used for the store now; leave that record unsubmitted.
7. **One-minute check** before submitting: Save is greyed (nothing unsaved); vi and en-US both
   have screenshots; the subscription shows "Ready to Submit"/"Prepare for Submission" with no
   missing-metadata warning; App Review contact and notes are filled; no red error on the page.
8. **Add for Review** > Submit. Report the build number and the time.

## Notes for Review (already in App Store Connect, for reference)

> Sonvella is an offline sound and music player. It needs no account or login: the bundled starter sounds play immediately (tap Play on the first screen). Optional downloadable packs come from Apple-hosted Background Assets; premium packs need the Sonvella Premium monthly auto-renewable subscription (Library > Collections to download > View subscription). Before the App Store sheet opens, the app shows the price, period, renewal and cancellation terms with Terms of Service and Privacy Policy links. Restore Purchases is in Library > Downloads & Storage. Optional Google Drive sync (Settings > Backup & sync) uses Google Sign-In only to store the user's own mixes and settings in the app's hidden Drive folder (drive.appdata scope); it is not an account for this app, so Sign in with Apple is not offered.

## If rejected

Read the message in Resolution Center, find the guideline, fix the cause in the repo (commit,
tell the owner), bump the build number, rebuild, upload, select the new build, resubmit. Never
resubmit the same build unchanged; reply in Resolution Center only with facts. Common ones for
this app family: 2.1 (crash, or the reviewer could not find a feature: add steps to the notes),
2.3.10 (another platform named), 3.1.1 (restore missing), 3.1.2 (subscription terms or EULA link), 4.8 (explain Google is
Drive storage only), 5.1.1 (privacy answers or policy do not match the app).
