# Google Drive sync

Optional. Listening never needs an account. When the listener connects, `lib/sync/drive_sync.dart` keeps `sonvella.listening.v1` (saved mixes and listening settings) and `sonvella.rituals.v1` in one file, `sonvella-sync.json`, in the hidden app folder of the listener's own Drive (`drive.appdata` scope: Sonvella cannot see any other file). Audio packs never sync; the store downloads them again on a new device, and the subscription returns through the store account.

Merge: three-way against the values of the last sync; a change on one side wins; when both sides changed, this device wins. A device's first sync against an existing Drive file takes the Drive copy, so a new phone's defaults never overwrite the listener's mixes. Writes carry the file version and retry after a conflict. A file from another app or a newer schema is refused. Disconnect revokes access and forgets the sync state; local data stays.

| Platform | State |
|---|---|
| Android | Ready (Play signing and upload key clients) |
| iOS, macOS | `GIDClientID` and URL scheme in Info.plist; macOS keychain group `com.google.GIDSignIn` and network client entitlement. Unverified on a device. |
| Web | Off until a Web OAuth client exists for the site's origin |
| Windows | Unsupported by Google Sign-In; the tile says so |

## Google Cloud

Project `sonvella-studio` (Sonvella), Drive API enabled, Google Auth Platform: External, **In production**, scope `drive.appdata` (non-sensitive, no verification), authorized domain `winka.top`, home `https://winka.top/`, privacy `https://winka.top/en/apps/sonvella/privacy/`, terms `https://winka.top/en/apps/sonvella/terms/`.

| Client | ID (`.apps.googleusercontent.com`) |
|---|---|
| Android, Play app signing, registered with `95:4A:99:FE:4B:25:DC:07:08:C7:60:E2:76:83:F3:2A:44:BE:C4:C3`, which is the first 20 bytes of the certificate's SHA-256, not its SHA-1. Google refuses the Play build (`UNREGISTERED_ON_API_CONSOLE`, device test 2026-11-28). Owner: set this client's SHA-1 to `7F:D7:B4:6E:0F:A0:35:2E:B5:1E:23:C4:11:D2:91:F7:12:D7:E6:AD` (the Play signing certificate's SHA-1, SHA-256 `95:4A:99:FE:…:7D:32`). | `1001691126019-aj9gu3sr3d9ip7gbu40ekll3vpukqr9s` |
| Android, upload key SHA-1 `05:AF:B7:8D:9B:E7:87:DE:5C:F5:25:33:EC:0F:57:96:74:28:4D:CE` | `1001691126019-l1rhf1nhe6tmlabt6g487lbr42gqjmgp` |
| iOS and macOS, bundle `studio.sonvella.sonvella` | `1001691126019-ico8erq10mfb5i1jjqre1i08va1md7of` |

A debug build signed with the local debug key needs its own Android client (package + debug SHA-1) before sign-in works.
