# Store console state

Recorded 27 November 2026 by the owner's setup session (Play Console, App Store Connect and Apple Developer, Winka Studio accounts). Media, builds and content approval stay with the main Sonvella workstream.

## Google Play (`studio.sonvella.sonvella`, app 4975002259130179045)

| Item | State |
|---|---|
| App content | Privacy policy, ads (none), content rating (IARC: ESRB Everyone, PEGI 3, 3+; online content and digital purchases declared), target audience 13+, data safety "no data collected or shared", government/financial/health/seller declarations: all done |
| Store settings | Category Music & Audio, email apps.winka.studio@gmail.com, website https://winka.top/ |
| Listing text | vi (default) and en-US from `android/fastlane/metadata/android`, pushed with `python tools/android/play.py listing` |
| Listing images | **Missing**: icon 512×512, feature graphic 1024×500, at least 2 phone screenshots. Put them in `android/fastlane/metadata/android/<lang>/images/` (`icon.png`, `featureGraphic.png`, `phoneScreenshots/*.png`) and run `python tools/android/play.py listing --images`. This is the last of the 12 setup tasks |
| Closed testing | Track "Sonvella Closed Test" has a draft without a bundle. Countries and testers unlock once the listing is complete |
| Subscription | Not created: Play needs an uploaded bundle with the BILLING permission first. Create subscription `sonvella_premium_monthly`, base plan `monthly`, auto-renewing 1 month, US$4.99, all countries |
| Upload key | `C:\Users\Winka\sonvella-upload.jks` (alias `upload`, SHA-256 `1D:73:C9:8C:40:86:D3:4D:A9:AB:20:70:5B:12:CF:EA:93:C7:D8:2B:1C:77:92:0C:2D:A4:CD:DF:14:96:13:E7`), passwords in `~/.secrets/sonvella-upload.properties`, copied to the ignored `android/key.properties`. The first uploaded bundle registers it with Play App Signing, so the machine that builds the first store bundle must use this key (copy both files) |

`tools/android/play.py check` gives a read-only report; `upload <aab> alpha` sends a bundle as a draft.

## Apple

| Item | State |
|---|---|
| Identifiers | App ID `studio.sonvella.sonvella` and `studio.sonvella.sonvella.StoreDownloader`, both with App Groups → `group.studio.sonvella.sonvella.content` (team 69TBX2U2XS) |
| App record | Sonvella, Apple ID 6839960742, SKU `sonvella`, iOS and macOS, primary language Vietnamese, full access |
| App information | Subtitle "Âm thanh để ngủ và tập trung", categories Music and Health & Fitness, age rating 9+ (wellness topics: yes, everything else none) |
| App privacy | Data Not Collected, published; privacy policy URL is the GitHub `docs/PRIVACY_POLICY.md` |
| Pricing | App free, 175 countries |
| iOS 1.0 page | Promotional text, description, keywords, support URL https://winka.top/, copyright, review contact, no sign-in. Screenshots and the build are missing. The macOS 1.0 page is still empty |
| Subscription | Group "Sonvella Premium" (22629047), product `sonvella_premium_monthly` (Apple ID 6839962860), 1 month, US$4.99 (Vietnam 149,000 ₫ by Apple's conversion), 175 countries, Vietnamese display name. Needs a review screenshot and goes to review with the first app version |
| Content rights | Not declared: answer it once the recording rights gate passes |

## Owner decisions

- 27 November 2026: one monthly subscription at about US$4.99 (replaces the US$2.99 / US$19.99 targets in the product specification). Use `sonvella_premium_monthly` as `productId` and `monthly` as the Play `basePlanId` in the store plan.

## 28 November 2026

- Play closed test "Sonvella Closed Test": release 0.1.2 (version code 3), completed. Night-sky UI, Codex artwork, real starter audio (8 files, hashes match `assets/registry/audio.json`), R8 keep rule for WorkManager (0.1.1 could crash at launch).
- Play listing vi and en-US: icon 512 and feature graphic from `store/`, five phone screenshots (1080x2160) of 0.1.2 on the emulator.
- Play subscription `sonvella_premium_monthly`, base plan `monthly`: active, 174 regions, US$4.99, VN 129,000 ₫, 7-day grace.
- Play Data safety: other user-generated content, collected, optional, App Functionality, encrypted in transit, deletion URL; sent for review.
- App Store App Privacy: Other User Content, not linked, no tracking, App Functionality; published.
- Google Cloud `sonvella-studio`: OAuth app in production, `drive.appdata` only (see `docs/DRIVE_SYNC.md`).

## 29 November 2026

- Owner: Play subscription `sonvella_premium_monthly` now has two active base plans, `monthly` (P1M, US$4.99, VN 99,000 ₫) and `yearly` (P1Y, US$29.99, VN 599,000 ₫), 174 regions. The app lists both from Play's product details (localized price, micros, currency, period), preselects yearly and computes "Save N%" from the two prices (rounded down, same currency only); the purchase uses the chosen base plan's offer token. Entitlement on Android is unchanged: any verified active purchase of `sonvella_premium_monthly`.
- Apple: the bridge asks for `sonvella_premium_monthly` and `sonvella_premium_yearly` (one group) and counts either as Premium. `sonvella_premium_yearly` is **not created** in App Store Connect yet; steps in `ios/MAC_AGENT_SUBMIT.md`.


## 29 December 2026

- Vietnam prices lowered (owner approved): monthly 99,000 to **79,000 ₫**, yearly 599,000 to **399,000 ₫**, on Google Play and in App Store Connect (`sonvella_premium_monthly` 6839962860, `sonvella_premium_yearly` 6840836619), read back after the change. US and every other country unchanged. Existing Play subscribers in Vietnam keep the old price until they are moved to the new one. The Microsoft Store add-ons are not changed yet (needs Partner Center).
