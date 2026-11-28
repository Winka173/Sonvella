# Device re-test of 0.2.3 (7), 28–29 November 2026

Play closed test "Sonvella Closed Test" 0.2.3 (7), installed by Google Play (`installerPackageName=com.android.vending`) after removing the local-testing 0.2.2 (6) build. Play served 0.2.3 (7). Status words as in [the full test](FULL_TEST_2026-11-28.md). The first session (28–29 Nov, tablet) was stopped by the owner's pause order; the second (29 Nov, 01:40–02:25) ran the phone, the tablet leftovers and the two-device Drive sync on a local release build.

| Device | Pass | Fail (fixed) | Not run |
|---|---|---|---|
| Tablet `emulator-5554`, Android 15, 2560x1600 | 23 | 2 | 2 (25, 26) |
| Phone `emulator-5556`, Android 15, 1080x2220 | 22 | 1 (21, on the local build) | 3 (25, 26; 20 not confirmed, see the row) |

Screenshots (local, git-ignored): `docs/evidence/screenshots/full-test-0.2.3/t*.jpg` (tablet), `p*.jpg` (phone).

## Tablet, Play build 0.2.3 (7)

| # | Case | Result | Notes |
|---|---|---|---|
| 1 | First run | Pass | Listen stage, Rain Observatory; cold start about 14 s on the loaded emulator. t03 |
| 2 | Bundled playback | Pass | Session PLAYING. |
| 3 | Notification and media keys (Android 13+) | Pass | Was Fail in 0.2.1: custom action Stop now has its icon, notification posted, media keys pause/play change the session. |
| 4 | Background: Home 20 s, screen off 20 s | Pass | PLAYING throughout. |
| 5 | Sleep timer, 1 min custom length | Pass | Countdown shown; PAUSED at about 60 s. t05 t06 |
| 6 | Pack covers on the Library shelf | Pass | Fixed in 0.2.2, now on the Play build. t07 |
| 7 | Free pack download (Nature Essentials I) | Pass | Dialog 126.8 MB / 126.9 MB, progress, Available offline in about 3.5 min. t09 t10 |
| 8 | K14: play a downloaded recording, leave Downloads | Pass | Still PLAYING "Rain and Thunder #1" after Back; mini player shows it. t11 t12 |
| 9 | K14: four downloaded recordings in the mixer, a fifth refused | Pass | "The mix is full. Remove a downloaded recording first." t14 t15 |
| 10 | K14: save a mix, favourite | Pass | TabletK14 "4 downloaded recordings"; Rain stick in Library Favorites. t17 t18 |
| 11 | K14: remove the pack while the mix plays | Pass | No crash, keeps PLAYING (removal has no confirmation). t19 |
| 12 | K14: reopen the mix | Pass | Skipped notice and "Get" per layer. t20 |
| 13 | K14: download again, layers come back | Fail, fixed | Two attempts ended in "Could not save this recording…" when the emulator's Wi-Fi dropped (wpa_supplicant reason 4) and Play cancelled the request; the third finished and all four layers showed "Downloaded recording". The message spoke of a recording for a collection download; now "Could not download this collection…" (EN/VI) with a test. t22 t23 t26 |
| 14 | Force stop and reopen (also an emulator cold boot) | Pass | Mixes kept; layers ready. t27 |
| 15 | Rituals with the mix | Pass | Focus runs its clock (it does not start sound by design); play from the mini player PLAYING with the downloaded layer. Journey (29 Nov, 01:42): Begin journey runs "The approach" 8:58, PLAYING; End journey goes back to the previous mix (Rain Observatory, paused as before). t45 t49 |
| 16 | Premium pack without a subscription | Pass | Snack bar "An active subscription is required for this collection." t35 |
| 17 | Paywall | Pass | ₫129,000 per month, Google Play only text. t36 |
| 18 | Buy with "Test card, always approves", premium download, mixer | Pass | Test subscription (5 min renewals); Birds and Wildlife downloaded; Alder Flycatcher played as a mixer strand; saved PremiumMix. t37 t39 t40 |
| 19 | Cancel in Play > Subscriptions (Sonvella only) | Pass | "Canceled", ends 00:42. t43 |
| 20 | Lock again after expiry | Pass | Checked 01:40 (ended 00:42): PremiumMix shows "Needs Premium" and "Get" on Alder Flycatcher; Birds and Wildlife stays listed as offline but Play offline is refused with "An active subscription is required for this collection." t46 t47 t48 |
| 21 | Drive connect | Fail, fixed in code | Connected ("Last synced 12:26 AM") but the TabletK14 mix and the Rain stick favourite made before connecting disappeared: the first sync took the older Drive copy whole. Fixed in `9d34e66` (see below); not yet re-checked on a device. t30 t31 Re-checked on 29 Nov with a local build of `594d367`: mixes survived, but the soundscape favourite was lost again; second fix below, then Pass on both devices. t50–t53 |
| 22 | Settings | Pass | Language, Backup & sync, Downloads, About "Version 0.2.3". t28 |
| 23 | Locales | Pass | Tiếng Việt in Settings; per-app ja-JP falls back to English. t32 t33 |
| 24 | Rotation (portrait on the tablet) | Pass | Rail and stacked stage; rotation settings restored after. t34 |
| 25 | Full-disk message | Not run | Not reproduced this run (passed on the local build in the full test). |
| 26 | Light and dark | Not run | Dark only by design; device theme not changed on a shared emulator. |
| 27 | Two devices on one Drive; reinstall and reconnect | Pass (local build with both fixes) | See "Drive sync on two devices" below. t53–t55 |

## Phone, Play build 0.2.3 (7)

Installed from Play after removing a local 0.2.2 build (`versionCode=7`, `installerPackageName=com.android.vending`), same tester account as the tablet.

| # | Case | Result | Notes |
|---|---|---|---|
| 1 | First run | Pass | Opens on the Listen stage, Rain Observatory; launch 0.9 s. p01 |
| 2 | Bundled playback | Pass | Listen now: session PLAYING. |
| 3 | Notification and media keys | Pass | Media notification posted; MEDIA_PAUSE / MEDIA_PLAY change the session. |
| 4 | Background: Home 20 s, screen off 20 s | Pass | PLAYING throughout. |
| 5 | Sleep timer, 1 min custom length | Pass | Countdown 0:56 in the top bar; PAUSED at 60 s. p05 |
| 6 | Pack covers on the Library shelf | Pass | p06 |
| 7 | Free pack download (Nature Essentials I) | Pass | Dialog 126.8 MB / 126.9 MB; Available offline (under 10 min; the wait missed the exact moment). p07 |
| 8 | K14: play a downloaded recording, leave Downloads | Pass | PLAYING "Rain and Thunder #1" after Back; mini player shows it. p08 |
| 9 | K14: four in the mixer, a fifth refused | Pass | "The mix is full. Remove a downloaded recording first." p09 |
| 10 | K14: save a mix, favourite | Pass | PhoneK14 "4 downloaded recordings"; Rain stick under Favorites. p10 |
| 11 | K14: remove the pack while the mix plays | Pass | No confirmation, no crash, same process, PLAYING. p11 |
| 12 | K14: reopen the mix | Pass | Each layer "Not downloaded here. Download it again." with Get. p12 |
| 13 | K14: download again | Pass | Get → Downloads → Download: done in 39 s, all four layers "Downloaded recording". p13 |
| 14 | Force stop and reopen | Pass | PhoneK14 kept, layers ready. p14 |
| 15 | Rituals: Focus and Journey | Pass | Focus counts from 25:00; Journey "The approach" 8:57, End journey returns to the previous mix (still PLAYING). p15 |
| 16 | Premium pack without a subscription | Pass | "An active subscription is required for this collection." p16 |
| 17 | Paywall | Pass | ₫129,000 per month, Google Play text. p17 |
| 18 | Test-card purchase, premium download, mixer | Pass | "Test card, always approves"; Birds and Wildlife downloaded in 15 s; Alder Flycatcher played as a strand; PhonePremium saved. p18 |
| 19 | Cancel in Play > Subscriptions (Sonvella only) | Pass | "Canceled", ends 02:07; Google One untouched. p19 |
| 20 | Lock again after expiry | Not confirmed | At 02:11, 02:16 and 02:17 premium recordings still played although Play's Subscriptions page already said "Expired on … 2:07 AM": Play Billing (`queryPurchasesAsync`, asked on every play) still returned the purchase. The app has no server to ask; the tablet was locked when checked 58 min after its expiry (case 20 above). Phone then moved to the sync build. |
| 21 | Drive connect | Fail, fixed | On the local build: see the sync section. |
| 22 | Settings | Pass | Language, Backup & sync, Downloads & Storage, About "Version 0.2.3". p22 |
| 23 | Vietnamese | Pass | Settings and Library in Vietnamese, no clipped text seen; back to Device language after. p23 |
| 24 | Rotation (landscape on the phone) | Pass | Rail on the left, player panel, playback kept PLAYING; rotation settings restored. p24 |
| 25 | Full-disk message | Not run | |
| 26 | Light and dark | Not run | Dark only by design. |

## Drive sync on two devices (local build)

Local release build of main (`594d367`, with `9d34e66`), x86_64 APK signed with the upload key (its OAuth client works with Drive), no asset packs; the Play-signed app was uninstalled first on each device. Tester account picked on the device, no consent prompt shown.

1. Tablet, before connecting: mix TabletSync and the Rain Observatory favourite. Connect: TabletSync kept and PremiumMix came from Drive (the `9d34e66` mix fix holds), but the favourite was gone. t50 t51 t52
   - Cause: the soundscape's own favourite (`favorite` in `sonvella.listening.v1`) was merged as a setting, and joining takes Drive's settings, so Drive's `false` replaced the new favourite. While playing, `adoptSynced` also skipped it.
   - Fix: `lib/sync/sync_merge.dart` merges `favorite` as a record (joining keeps it when either side has it; afterwards three-way, so an unfavourite travels); `lib/session.dart` applies it while playing. Test `a soundscape favourite made before connecting survives joining…` in `test/sync_devices_test.dart` (failed before the fix).
2. Tablet, reinstalled with the fixed build: mix TabletFav and the favourite made before connecting; connect: favourite kept, TabletFav kept, TabletSync and PremiumMix back from Drive. t53
3. Phone, fixed build: mix PhoneSync and the Aria favourite before connecting; connect: 4 mixes, both favourites (its own and the tablet's). Tablet Sync now: PhoneSync and the Aria favourite arrive. p25 p26 t54
4. Both devices saved a mix before either synced (TabletAfter, PhoneAfter); Sync now tablet, phone, tablet: both show the same 6 mixes. p27 t55
5. Phone uninstalled and reinstalled, connect: all 6 mixes back; tablet Sync now keeps 6 and both favourites. p28
6. Removing TabletAfter on the phone (with confirmation) and syncing both: 5 mixes on both, the delete travelled.

Note: a new device that joins takes Drive's current mixer settings, including a downloaded layer from the other device's current mix, so mixes saved on it next carry that layer (by design: Drive's settings win on join).

## Drive sync audit (rule "Sync never empties the other devices")

Read `lib/sync/drive_sync.dart`, `lib/session.dart`, `lib/rituals/rituals_view.dart`. The sync file held each preferences key as one value, merged whole:

- Both devices changed something since the last sync (any fader move counts): the second device's copy replaced Drive and the first device then took it, deleting its own new mixes.
- First sync of a fresh install, and connecting again after Disconnect, took the Drive copy whole: mixes and favourites made on this device were lost (seen on the tablet, case 21).
- A mix saved while a sync ran was written over by the pulled value; a session that was playing ignored the pull and later wrote its stale copy back as the winner.
- A listening state from a newer app version would have been applied and then fail to restore.
- No path deletes the Drive file; Disconnect keeps local data; there is no Delete-all control.

Fix `9d34e66`: `lib/sync/sync_merge.dart` merges mixes by name, favourites as sets and focus history by row; settings field by field. Only a deliberate delete travels (time-stamped tombstone `deletedMixes`; rituals `cleared` time). Turning sync on drops any old base and joins. A key changed during a sync keeps its old base and syncs again. `ListeningSession.adoptSynced` merges what Drive brought with what is on screen (levels stay while playing). Newer listening data is refused. `test/sync_devices_test.dart`: two or three devices sharing one Drive folder (both-changed, fresh install joins, reinstall, disconnect/reconnect, stale base, deliberate delete, mid-sync save, pending write, playing, newer version, rituals history).

## Repository checks

29 Nov, after the favourite fix: `flutter analyze --no-pub` no issues; `flutter test --no-pub -j 2` 105 pass, 4 skipped; `check.py` (2,487 trace records, 44 documents, 311 EN/VI pairs) and `trace.py --check` pass.

## Open

- Phone case 20: Play kept returning the expired test subscription for at least 10 minutes; check again on a device with the Play build some time after a subscription ends.
- Full-disk message (25) and light/dark (26) on both devices.
- The fixes (`9d34e66`, the favourite merge) reach testers only with the next Play build; both emulators now run the local build, not the Play one.
