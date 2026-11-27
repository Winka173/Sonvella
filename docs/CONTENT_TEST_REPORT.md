# Store content delivery tests

Windows development checkpoint, 27 November 2026. Flutter 3.50.1, Dart 3.14.0, Google Play Asset Delivery 2.3.0, Play Billing 9.1.0 and bundletool 1.18.3.

| Scope | Result |
|---|---|
| Pack pipeline | Five Python tests passed. Coverage includes regenerated Android and Apple manifests, hashes, versions and duplicate/dependency gates, pending release rejection, optional Apple catalog input and deterministic optimization across 600–20,000 synthetic assets. Two WAV files use 12,480,088 raw bytes and retain their original bytes. |
| Shared Flutter content | Five matching-source tests passed in an isolated Flutter harness. Verified mapping, dependency order, debug gating, corrupt media, additive catalog validation and premium denial before fetch and playback. The repo's full Windows Flutter test runner requires MSVC for the pre-existing SoLoud build hook. |
| Android debug AAB | Built and validated by bundletool. Two on-demand pack modules and an app-bundled catalog. The API 36 device-size estimate for base plus both packs was about 175 MB compressed. The dev-only packs use the existing rights-verified rain files. |
| Android PAD local testing | On an API 36 emulator, official `--local-testing` extracted both WAVs to Play asset-pack storage and matched the catalog SHA-256. Airplane mode and Wi-Fi disabled, force-stop/reopen and pack playback advanced AudioFlinger output. PAD then removed the dependent pack and kept its separate dependency. [Measurements](evidence/store-pad-local.json) · [Screenshot](evidence/screenshots/store-downloads-android.png) |
| Chromium starter regression | Eleven checks passed in Chrome 158.0.8127.37 with the migrated build. Offline cache, starter sample outputs, six rain editions, sharing, journeys and Vietnamese compact navigation. Zero runtime errors and zero external requests. [Browser evidence](evidence/store-web-starter.json) |
| Inventory and source | Verified SHA-256 of 999 archived source recordings. Bundled credits pack audited, Flutter analysis passed and dependency inventory regenerated. Original prompt bytes preserved. |
| Apple packaging and runtime | Validated generated Apple manifest structure and byte-matching pack inputs locally. Portable Ruby and xcodeproj generated and reopened the iOS and macOS project graphs twice, verifying one dependency, one embedded extension and the referenced Swift source. Xcode compilation, signing and hardware execution remain unverified. Official .aar creation needs `xcrun ba-package` or Apple's Linux tooling. |
| Real store delivery and payments | Blocked on approved optional media, signed binaries, non-game Play listing, Apple App Group and App Store Connect access. No public or private store uploads, no billing transaction. Production asset gate rejects pending production/listening approvals. |

Device network restriction, real store download recovery and cancellation, Apple removal, store update transitions, long soak/scale UI performance, subscription lifecycle and physical power/routing remain release validation items. The superseded static prototype's evidence remains in the historical evidence directory.
