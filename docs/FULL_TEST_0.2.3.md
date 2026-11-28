# Device re-test of 0.2.3 (7), 28–29 November 2026

Play closed test "Sonvella Closed Test" 0.2.3 (7), installed by Google Play (`installerPackageName=com.android.vending`) after removing the local-testing 0.2.2 (6) build. Play served 0.2.3 (7). Status words as in [the full test](FULL_TEST_2026-11-28.md). The run was stopped early by the owner's pause order (PC overloaded), so the phone and the two-device sync cases are still open.

| Device | Pass | Fail (fixed) | Not run |
|---|---|---|---|
| Tablet `emulator-5554`, Android 15, 2560x1600 | 22 | 2 | 5 |
| Phone `emulator-5556`, Android 15, 1080x2220 | 0 | 0 | all: held by another agent's lock the whole session (23:14–00:45) |

Screenshots (local, git-ignored): `docs/evidence/screenshots/full-test-0.2.3/t*.jpg`.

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
| 15 | Rituals with the mix | Pass | Focus runs its clock (it does not start sound by design); play from the mini player PLAYING with the downloaded layer. Journey not started (pause order). t45 |
| 16 | Premium pack without a subscription | Pass | Snack bar "An active subscription is required for this collection." t35 |
| 17 | Paywall | Pass | ₫129,000 per month, Google Play only text. t36 |
| 18 | Buy with "Test card, always approves", premium download, mixer | Pass | Test subscription (5 min renewals); Birds and Wildlife downloaded; Alder Flycatcher played as a mixer strand; saved PremiumMix. t37 t39 t40 |
| 19 | Cancel in Play > Subscriptions (Sonvella only) | Pass | "Canceled", ends 00:42. t43 |
| 20 | Lock again after expiry | Not run | Pause order came at 00:44; the subscription expires by itself. |
| 21 | Drive connect | Fail, fixed in code | Connected ("Last synced 12:26 AM") but the TabletK14 mix and the Rain stick favourite made before connecting disappeared: the first sync took the older Drive copy whole. Fixed in `9d34e66` (see below); not yet re-checked on a device. t30 t31 |
| 22 | Settings | Pass | Language, Backup & sync, Downloads, About "Version 0.2.3". t28 |
| 23 | Locales | Pass | Tiếng Việt in Settings; per-app ja-JP falls back to English. t32 t33 |
| 24 | Rotation (portrait on the tablet) | Pass | Rail and stacked stage; rotation settings restored after. t34 |
| 25 | Full-disk message | Not run | Not reproduced this run (passed on the local build in the full test). |
| 26 | Light and dark | Not run | Dark only by design; device theme not changed on a shared emulator. |
| 27 | Two devices on one Drive; reinstall and reconnect | Not run | Needs the phone (locked) and a build with `9d34e66`; covered by host tests below. |

## Drive sync audit (rule "Sync never empties the other devices")

Read `lib/sync/drive_sync.dart`, `lib/session.dart`, `lib/rituals/rituals_view.dart`. The sync file held each preferences key as one value, merged whole:

- Both devices changed something since the last sync (any fader move counts): the second device's copy replaced Drive and the first device then took it, deleting its own new mixes.
- First sync of a fresh install, and connecting again after Disconnect, took the Drive copy whole: mixes and favourites made on this device were lost (seen on the tablet, case 21).
- A mix saved while a sync ran was written over by the pulled value; a session that was playing ignored the pull and later wrote its stale copy back as the winner.
- A listening state from a newer app version would have been applied and then fail to restore.
- No path deletes the Drive file; Disconnect keeps local data; there is no Delete-all control.

Fix `9d34e66`: `lib/sync/sync_merge.dart` merges mixes by name, favourites as sets and focus history by row; settings field by field. Only a deliberate delete travels (time-stamped tombstone `deletedMixes`; rituals `cleared` time). Turning sync on drops any old base and joins. A key changed during a sync keeps its old base and syncs again. `ListeningSession.adoptSynced` merges what Drive brought with what is on screen (levels stay while playing). Newer listening data is refused. `test/sync_devices_test.dart`: two or three devices sharing one Drive folder (both-changed, fresh install joins, reinstall, disconnect/reconnect, stale base, deliberate delete, mid-sync save, pending write, playing, newer version, rituals history).

## Repository checks

`flutter analyze --no-pub`: no issues. `flutter test --no-pub`: 92 pass before the wording test, content test file green after. `check.py` and `trace.py --check`: pass.

## Open

Phone cases 1–24; expiry lock (20); two-device Drive sync and reinstall on devices with a build containing `9d34e66` (the local release build in `D:\Sonvella-retest` failed: Kotlin incremental caches across drives, then the Gradle daemon was lost under load).
