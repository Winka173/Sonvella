# Sonvella: build, upload and submit to the App Store (brief for the Mac agent)

You are an agent on the owner's MacBook. Goal: get **Sonvella** approved on the first review.
Work top to bottom, stop at the first failed check and report it. Never submit with an open item.
The owner signs in to Apple and Google; you never type passwords or 2FA codes. Never commit
secrets (`*.p8`, `monetization.local.json`, signing files).

| | |
|---|---|
| App Store Connect app | Sonvella, Apple ID `6839960742` |
| Bundle ID | `studio.sonvella.sonvella` (team `69TBX2U2XS`, automatic signing) |
| Subscription | `sonvella_premium_monthly`, Auto-Renewable Subscription (group "Sonvella Premium" 22629047, 1 month, US$4.99), Apple ID `6839962860` |
| Extensions | StoreDownloader (Background Assets) |
| Age rating | 9+ |
| Privacy policy | https://github.com/Winka173/Sonvella/blob/main/docs/PRIVACY_POLICY.md (switch to https://winka.top/en/apps/sonvella/privacy/ once that page is live) |
| Store text and screenshots | `ios/fastlane/metadata/<locale>/` in the repo; screenshots in (none yet: make them from the release build on the simulator, iPhone 6.9" and iPad 13") (see `ios/APP_STORE_GUIDE.md` if present) |

## 1. Prepare the Mac (once)

- Flutter **3.50.1** (Sonvella needs Dart 3.14; Handy's 3.44.9 cannot build it), Xcode 26+, CocoaPods.
- Repo `Sonvella`, branch `main`, `git pull`. Follow `AGENTS.md` there.
- **Audio is not in git.** `assets/audio/` (and the pack sources under `content/distribution/`) must be restored from the media owner's machine before building; the build fails without them. Artwork, icons and fonts are in git. Run the repo's asset gate and credits checks first (`docs/RELEASE_CHECKLIST.md`); never bypass a gate to make a store build. The fonts (`assets/fonts/*.ttf`) are in git.
- Background Assets: in the Apple Developer team, register the downloader identifier and the App Group (see `docs/STORE_CONTENT_SETUP.md`) and let Xcode manage signing for both targets.
- Xcode > Settings > Accounts: the owner adds the developer Apple ID.
- For command-line uploads an App Store Connect API key (App Manager) at `~/.appstoreconnect/private_keys/AuthKey_<KEYID>.p8`; ask the owner to create it, or use Transporter/Xcode Organizer signed in by the owner.

## 2. Pre-flight checks (all must pass)

- [ ] Long FLAC from a downloaded pack plays (K11 in `docs/KNOWN_LIMITATIONS.md`): the `path` call in `ios/Runner/AppleContentBridge.swift` was written on Windows and never compiled. Build iOS and macOS, download one free pack (TestFlight or the Background Assets mock server) and play a long bed and a music track from it. If `AssetPackManager.url(for:)` does not compile, fix the call against the Xcode 26 SDK, keeping the size check, and commit the fix.
- [ ] Info.plist has `ITSAppUsesNonExemptEncryption` = false (no export-compliance question per upload).
- [ ] `ios/Runner/PrivacyInfo.xcprivacy` exists and is in the Runner target's Copy Bundle Resources (and in every extension that has one). Without it the upload gets ITMS-91053.
- [ ] Every `NS*UsageDescription` the app needs is present and says why (camera, photo library, Face ID...). A missing one crashes at first use: rejection 2.1 / ITMS-90683.
- [ ] No text on any App Store page or screenshot mentions Android, Google Play or another platform (2.3.10). The repo's metadata was cleaned on 2026-11-28; check the vi and en-US text on the website too.
- [ ] The version string in App Store Connect equals the build's `CFBundleShortVersionString` (pubspec `version:` before the `+`). Before the first submission you may rename the ASC version to match.
- [ ] The subscription `sonvella_premium_monthly` is **Ready to Submit**, has a review screenshot and a display name, and is attached to this version (version page > In-App Purchases and Subscriptions > +). A first IAP can only be reviewed together with an app version (2.1).
- [ ] Restore Purchases is reachable without buying anything (3.1.1).
- [ ] Privacy policy URL opens (HTTP 200) and the Support URL opens.
- [ ] App Privacy answers match the list below and the Google Play Data safety form.
- [ ] Age rating questionnaire (2026 version with 13+/16+/18+) answered; expected result: 9+.
- [ ] TestFlight: install on a real iPhone and run the smoke test below before submitting (2.1 crashes are the top rejection).
- [ ] Screenshots show this build's real screens (2.3.3) at iPhone 6.9" 1320x2868 and iPad 13" 2064x2752 (Sonvella runs on iPad).
- [ ] Notes for Review are filled (text below) and Sign-in required is **off**.
- [ ] App Review contact phone is in international form (+84...).
- [ ] 3.1.2: the App Store description ends with a Terms of Use (EULA) link and a Privacy Policy link, e.g. `Terms of Use: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/` or the app's own terms page; or set a custom EULA in App Information.
- [ ] The subscription group has at least one localization (display name) and the subscription has a localized name and description in vi and en-US.

Quick local checks from the app folder:

```sh
/usr/libexec/PlistBuddy -c 'Print :ITSAppUsesNonExemptEncryption' ios/Runner/Info.plist   # false
ls ios/Runner/PrivacyInfo.xcprivacy && grep -c PrivacyInfo.xcprivacy ios/Runner.xcodeproj/project.pbxproj   # >= 4
grep -o 'NS[A-Za-z]*UsageDescription' ios/Runner/Info.plist | sort -u
grep -ril -E 'android|google play' ios/fastlane/metadata || echo 'metadata clean'
curl -s -o /dev/null -w '%{http_code}\n' 'https://github.com/Winka173/Sonvella/blob/main/docs/PRIVACY_POLICY.md'   # 200
```

## 3. Build

Pick a build number higher than every build already uploaded for this app (App Store Connect >
TestFlight shows them); `<N>` below.

```sh
cd <Sonvella repo>
flutter build ipa --release --obfuscate --split-debug-info=build/symbols --build-number=<N>
```

If signing fails the first time: `open ios/Runner.xcworkspace`, select Runner and each extension
target > Signing & Capabilities > Automatically manage signing, team `69TBX2U2XS`, then build again.
Check the archive: `unzip -l build/ios/ipa/*.ipa | grep -c PrivacyInfo.xcprivacy` (at least 1).

## 4. Upload

Any one of:
- `xcrun altool --upload-app -f build/ios/ipa/*.ipa -t ios --apiKey <KEYID> --apiIssuer <ISSUER>`
- Transporter app (owner signed in) > drag the `.ipa` > Deliver.
- Xcode > Window > Organizer > Distribute App > App Store Connect.

Wait until the build shows **Ready to Submit / Complete** in TestFlight (5 to 30 minutes). Read any
email from App Store Connect about ITMS warnings and fix them before going on.

## 5. TestFlight smoke test on a real iPhone (before submitting)

- Fresh install, open, finish the first-run guide, use the main feature end to end.
- Airplane mode: the app still opens and works (it is local-first).
- Buy the subscription with a Sandbox account (Users and Access > Sandbox), kill the app, reinstall, **Restore Purchases** brings it back.
- Settings > Sync > connect Google: Google's page opens and returns to the app; disconnect works.
- Rotate, Dynamic Type at the largest size, dark mode: nothing is cut off or overlapping.
- Play the starter sound with the screen locked: audio keeps playing and Now Playing controls work.

## 6. Store page (metadata and screenshots)

The repo has text for 20 locales plus vi and en-US descriptions without Android mentions.
Upload text and screenshots without submitting (from the folder that contains `ios/`):

```sh
SHOTS="$HOME/Library/CloudStorage/OneDrive-Personal/Documents/AppStore-Screenshots/Sonvella"
cd ios && fastlane deliver --app_identifier studio.sonvella.sonvella --metadata_path fastlane/metadata \
  --screenshots_path "$SHOTS" --overwrite_screenshots --skip_binary_upload \
  --run_precheck_before_submit false --force
```

Then on the website, version page:
- **Build**: select build `<N>`.
- **In-App Purchases and Subscriptions**: add `sonvella_premium_monthly`.
- **App Privacy** (App Store Connect > the app > App Privacy). **Already set and published on
  2026-11-28**; only check it still reads like this. It says "Yes, we collect data" with
  exactly these types; for each: *not* linked to the user's identity, *not* used for tracking,
  purpose **App Functionality** only. The data leaves the device only when the user turns on
  Google Drive sync and is stored in their own Drive:
  - User Content: Other User Content (saved mixes, listening settings and rituals, only when the user connects Google Drive)
  If it differs, fix it and Publish.
- **App Review Information**: Sign-in required **off**; contact Quoc Nguyen, +84 phone, email
  apps.winka.studio@gmail.com; Notes:

> Sonvella is an offline sound and music player. It needs no account or login: the bundled starter sounds play immediately (tap Play on the first screen). Optional downloadable packs come from Apple-hosted Background Assets; premium packs need the Sonvella Premium monthly auto-renewable subscription (Library > Downloads & Storage). The subscribe sheet shows price, period, renewal and cancellation terms with Terms of Service and Privacy Policy links; Restore Purchases is on the same screen. Optional Google Drive sync (Settings > Sync) uses Google Sign-In only to store the user's own data in the app's hidden Drive folder (drive.appdata scope). It is not an account for this app, there is no sign-up, and the app never sees other Drive files, so Sign in with Apple does not apply (4.8). Turning sync off keeps all data on the device. 

## 7. Submit

Version page > **Add for Review** > Submit. Release: "Manually release this version" (the owner
presses Release after approval). Then report: build number, submission time, anything you changed.

## 8. If rejected

Read the message in Resolution Center, find the guideline, fix the cause in the repo (commit on a
branch, tell the owner), bump the build number, re-run sections 2 to 7. Never resubmit the same
build unchanged. Reply in Resolution Center only with facts (what changed, where to find it).
Common ones for this app family: 2.1 (crash or a feature the reviewer could not find: add steps to
the notes), 2.3.10 (other platform named), 3.1.1 (restore missing), 3.1.2 (subscription terms or EULA link missing), 4.8 (explain Google is Drive storage only), 5.1.1 (privacy answers or policy do not match the app).
