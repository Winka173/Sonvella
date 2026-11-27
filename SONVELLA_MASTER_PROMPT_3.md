# SONVELLA — STORE-HOSTED CONTENT DELIVERY & OFFLINE AUDIO ARCHITECTURE

## 0. CRITICAL PRODUCT DECISION — REPLACE CLOUDFLARE R2

The previous Cloudflare R2 architecture has been canceled.

Sonvella will use native application store infrastructure as its primary content distribution mechanism.

The approved architecture is:

- Android: Google Play Asset Delivery.
- iOS: Apple-hosted Background Assets on supported operating system versions.
- macOS: Apple-hosted Background Assets where officially supported.
- Older iOS versions: Curated bundled content.
- Windows: Bundled content.
- Web: Curated starter library.
- All platforms: Local-first audio processing and offline playback wherever technically supported.

This document completely supersedes the previous Cloudflare R2 Content Delivery Prompt.

It supplements, but does not replace:

- The original Sonvella Master Product Development Prompt.
- Audio Quality Overhaul V2.
- Token Optimization Protocol.
- Existing approved product requirements.
- Existing design system.
- Existing audio engine architecture.

Do not restart the project.

Inspect the current implementation and migrate incrementally.

Preserve all approved features, high-quality assets, user experience improvements, and working functionality.

---

# 1. NON-NEGOTIABLE REQUIREMENTS

Sonvella must remain:

- Advertisement-free.
- Subscription-based.
- Offline-first.
- Privacy-focused.
- Independent of proprietary backend infrastructure.
- Independent of an online application database.
- Independent of mandatory user accounts.
- Independent of paid runtime AI APIs.
- Independent of usage-based external content hosting.

Do not introduce:

- Cloudflare R2.
- Cloudflare Workers.
- Amazon S3.
- Firebase Storage.
- Supabase Storage.
- Google Cloud Storage.
- Azure Blob Storage.
- Custom CDN infrastructure.
- Custom REST API servers.
- GraphQL servers.
- VPS infrastructure.
- Mandatory authentication servers.
- Custom subscription verification servers.
- Third-party content hosting that can generate unexpected usage-based bills.

Official Google Play and Apple platform APIs are allowed.

Native store billing and native asset delivery systems are explicitly approved.

Normal developer account fees, store commissions, and applicable taxes are separate from content hosting costs.

Do not activate paid external services without explicit owner authorization.

The architecture must prioritize predictable operating costs.

---

# 2. REMOVE THE PREVIOUS CLOUDFLARE ARCHITECTURE

Audit the repository for existing Cloudflare-related implementation.

Identify:

- R2 content providers.
- R2 configuration.
- S3-compatible storage clients.
- Cloudflare Workers.
- R2 publishing scripts.
- Remote bucket URLs.
- Cloudflare credentials.
- R2 environment variables.
- R2-specific cost estimation tools.
- R2-specific documentation.
- R2-specific dependencies.
- R2-specific CI/CD configuration.
- R2-specific tests.

Remove or replace obsolete Cloudflare-specific functionality.

However, preserve reusable components such as:

- Content catalogs.
- Asset metadata.
- Stable asset identifiers.
- Content hashing.
- Dependency graphs.
- Local asset resolution.
- Download management.
- Storage management.
- Entitlement management.
- Asset quality validation.
- License validation.
- Content production tools.
- Release management.
- Offline playback.
- Existing UI components.

Do not delete valuable production assets.

Do not delete remote resources or revoke external credentials without explicit owner authorization.

If an existing Cloudflare account or bucket requires cleanup, document the required owner actions.

Ensure that production Sonvella builds no longer depend on Cloudflare services.

Update AGENTS.md and architectural documentation to prevent future agents from accidentally reintroducing the canceled architecture.

---

# 3. OFFICIAL PLATFORM RESEARCH

Before implementation, research current official documentation for:

## Google Play

- Play Asset Delivery.
- Android App Bundle.
- Play Asset Delivery libraries.
- Asset pack Gradle configuration.
- Install-time delivery.
- Fast-follow delivery.
- On-demand delivery.
- Asset pack size limits.
- Maximum application size.
- Maximum number of asset packs.
- Asset pack update behavior.
- Asset pack removal.
- Download progress.
- Network restrictions.
- Local testing.
- Internal app sharing.
- Internal testing tracks.
- Google Play Billing.
- Subscription lifecycle.

## Apple

- Background Assets.
- Apple-hosted Background Assets.
- Managed asset packs.
- Essential assets.
- Prefetch assets.
- On-demand assets.
- Asset pack identifiers.
- Asset pack versions.
- Asset pack manifests.
- Asset pack size limits.
- Total hosted storage limits.
- Maximum number of asset packs.
- Background Download Extensions.
- App Groups and entitlements where required.
- App Store Connect asset pack management.
- Asset pack review and publication.
- Independent asset pack updates.
- Supported operating system versions.
- Xcode and SDK requirements.
- StoreKit.
- TestFlight and supported testing workflows.

## Other platforms

- Windows application packaging and distribution limits.
- macOS distribution requirements.
- Browser audio playback.
- Browser storage limitations.
- Web offline behavior.

Use official documentation as the primary authority.

Do not hardcode historical platform limits without verification.

Planning assumptions from previous discussions include approximately 34 GB total Google Play delivery capacity and 200 GB Apple-hosted asset capacity, subject to current platform rules and application eligibility.

Verify these assumptions before relying on them.

Confirm that Sonvella, as a non-game audio application, is eligible for the selected delivery mechanisms and intended content types.

Do not assume game-specific capabilities automatically apply to every application.

Record source URLs, verification dates, confirmed limitations, and unresolved questions.

---

# 4. PRIMARY SYSTEM ARCHITECTURE

Implement the following architecture:

Production Workstation
→ AI Audio and Music Production
→ Audio Mastering
→ Subjective Listening Review
→ Technical Quality Validation
→ Licensing Validation
→ Distribution Encoding
→ Asset Registry
→ Content Catalog Builder
→ Platform Asset Pack Builder
→ Google Play / Apple App Store
→ Native Content Delivery Provider
→ Local Content Resolver
→ Sonvella Audio Engine

All real-time audio processing must remain local.

This includes:

- Audio mixing.
- Equalization.
- Spatial audio.
- HRTF processing.
- Convolution reverb.
- Acoustic simulation.
- Dynamic sound events.
- Living Worlds.
- Infinite Music.
- Sound Journey automation.
- Adaptive soundscapes.
- Audio normalization.
- Limiting.
- Crossfading.
- Procedural audio generation.

Do not move audio processing to remote infrastructure.

AI generation must primarily occur during development and content production.

Users must not need to download large AI models merely to listen to Sonvella content.

---

# 5. UNIFIED CONTENT DELIVERY ABSTRACTION

Create a shared Flutter content delivery abstraction.

Potential components:

- ContentDeliveryProvider
- BundledContentProvider
- AndroidPlayAssetDeliveryProvider
- AppleBackgroundAssetsProvider
- WindowsBundledContentProvider
- WebStarterContentProvider
- DevelopmentContentProvider
- ContentCatalogRepository
- ContentResolver
- AssetPackManager
- DownloadCoordinator
- ContentDependencyResolver
- ContentStorageManager
- ContentEntitlementService
- ContentIntegrityVerifier
- ContentAvailabilityService

Adapt these names to the existing architecture.

Avoid unnecessary duplication.

The Flutter UI and audio engine must not need to know whether an asset originated from Google Play, Apple, or bundled resources.

Define shared operations for:

- Checking content availability.
- Resolving an asset.
- Checking pack status.
- Requesting a pack.
- Observing download progress.
- Canceling a download where supported.
- Removing a pack where supported.
- Checking for content updates.
- Resolving dependencies.
- Checking storage requirements.
- Reporting platform capabilities.
- Recovering from failures.

Use explicit capability reporting.

Do not assume that every provider supports every operation.

For example, pause, resume, removal, background downloading, and update behavior may differ across platforms.

The UI must reflect actual supported capabilities.

Do not implement fake platform functionality.

---

# 6. PLATFORM-INDEPENDENT ASSET IDENTIFIERS

Every distributable asset must have a stable logical identifier.

Examples:

- rain.window.soft.001
- rain.forest.heavy.001
- ocean.night.shore.001
- music.piano.moonlit.001
- music.lofi.midnight.001
- stem.fantasy.strings.001
- world.medieval.tavern.001
- journey.sleep.deep.001
- visual.space.nebula.001
- acoustic.cathedral.large.001

Logical identifiers must remain independent of:

- Android asset pack names.
- Apple asset pack identifiers.
- Local filesystem paths.
- File extensions.
- Encoding variants.
- Platform-specific package versions.

User-created soundscapes, favorites, rituals, and Sound Journeys must reference stable logical identifiers.

Never store temporary platform asset paths as permanent user data.

This is especially important because native store-managed asset locations may change after application updates.

---

# 7. SHARED CONTENT REGISTRY

Maintain one authoritative content registry.

Do not maintain separate manually edited Android and Apple content databases.

The registry must contain relevant metadata:

- Stable asset ID.
- Asset version.
- Asset category.
- Subcategory.
- Localized title.
- Localized description.
- Search keywords.
- Tags.
- Duration.
- Codec.
- File size.
- Sample rate.
- Channel configuration.
- Loudness.
- Peak information.
- Loop points.
- Content hash.
- Premium entitlement requirement.
- Artwork references.
- Content dependencies.
- Quality variants.
- Platform compatibility.
- Minimum application version.
- License reference.
- Production approval status.
- Subjective listening approval status.
- Deprecation status.
- Replacement asset reference.

Music metadata should additionally include:

- Genre.
- Mood.
- Tempo.
- Musical key.
- Musical scale.
- Instrumentation.
- Arrangement information.
- Stem compatibility.
- Listening purpose.

Spatial audio metadata should additionally include:

- Source configuration.
- Spatial compatibility.
- HRTF requirements.
- Distance behavior.
- Acoustic environment references.
- Stereo or multichannel information.
- Spatial rendering recommendations.

Generate platform-specific mappings automatically from this registry.

---

# 8. PLATFORM ASSET PACK MAPPING

Create a generated mapping between logical asset identifiers and platform-specific asset locations.

Example conceptual mapping:

- Logical asset: music.piano.moonlit.001
- Android pack: music_piano_01
- Apple pack: music.piano.collection.01
- Relative path: music/moonlit.m4a
- Content version: 3
- SHA-256: generated content hash

The same logical asset may be delivered through different pack structures on different platforms.

Do not require identical Android and Apple packaging.

Optimize each platform independently while maintaining a unified user-facing library.

The mapping must be generated automatically.

Do not manually maintain thousands of platform-specific file references.

---

# 9. CONTENT PACK STRATEGY

Do not place the entire Sonvella library into one enormous asset pack.

Do not create one asset pack per audio file.

Design content packs around meaningful user experiences and shared dependencies.

Suggested initial target:

- Approximately 40–60 asset packs.
- Approximately 30–200 MB per ordinary downloadable pack.
- Smaller packs for frequently accessed content.
- Larger packs only where dependencies or content structure justify them.

These are planning targets, not fixed requirements.

Determine the final pack structure from:

- Actual encoded asset sizes.
- Platform limits.
- Expected download behavior.
- Shared dependencies.
- User experience.
- Update frequency.
- Storage efficiency.
- Subscription content organization.

Reserve sufficient platform capacity for future expansion.

Do not exhaust the maximum asset pack count during the first release.

---

# 10. RECOMMENDED CONTENT PACK FAMILIES

Organize the library into the following logical families.

## Starter content

- Starter Sounds.
- Starter Music.
- Starter Living Worlds.
- Starter Sound Journeys.
- Starter Infinite Music.
- Essential Artwork.
- Essential Acoustic Resources.

## Natural environments

- Soft Rain.
- Heavy Rain.
- Thunderstorms.
- Ocean and Beaches.
- Rivers and Waterfalls.
- Forest and Jungle.
- Birds and Wildlife.
- Wind and Weather.
- Seasonal Nature.

## Everyday environments

- Fireplace and Cozy Rooms.
- Cafe and Restaurants.
- Libraries and Study Rooms.
- Home and Comfort.
- City and Night.
- Transportation.
- Fans and Machines.

## Immersive environments

- Medieval Worlds.
- High Fantasy.
- Dark Fantasy.
- Mythological Worlds.
- Science Fiction.
- Deep Space.
- Cyberpunk.

## Music

- Ambient Music.
- Lo-fi and Chillhop.
- Soft Piano.
- Neoclassical.
- Cinematic Ambient.
- Medieval and Celtic.
- Fantasy RPG Music.
- Space Ambient.
- Synthwave.
- Jazz and Acoustic.
- Zen and Meditation.
- Dreamscapes.
- Dark Academia.
- Experimental Music Collections.

## Sensory audio

- ASMR.
- Tapping and Brushing.
- Paper and Fabric.
- Water Textures.
- Soft Mechanical Sounds.
- Noise and Frequency Resources.

## Advanced audio experiences

- Infinite Music Instruments and Stems.
- Living World Event Libraries.
- Sound Journey Resources.
- Spatial Audio Resources.
- Acoustic Impulse Responses.
- HRTF Resources.

## Visual content

- Cozy Visual Worlds.
- Nature Visual Worlds.
- Fantasy Visual Worlds.
- Science Fiction Visual Worlds.
- Cyberpunk Visual Worlds.
- Pixel Art Visual Worlds.
- Seasonal Visual Collections.

The pack builder may combine or subdivide these families according to actual platform constraints.

Do not reduce the approved content scope merely to fit this suggested organization.

---

# 11. AUTOMATIC ASSET PACK OPTIMIZER

Implement a reusable asset pack optimization tool.

The tool should analyze:

- Asset sizes.
- Asset categories.
- Content dependencies.
- Shared resources.
- Collection membership.
- Premium status.
- Update frequency.
- Platform limits.
- Expected download granularity.

Support deterministic pack generation.

Objectives:

- Minimize unnecessary downloads.
- Minimize duplicated assets.
- Minimize pack count.
- Minimize storage overhead.
- Preserve meaningful collection boundaries.
- Preserve future expansion capacity.
- Avoid frequently changing large shared packs.
- Keep starter content compact.

Generate reports containing:

- Total number of packs.
- Total distribution size.
- Install-time size.
- On-demand size.
- Largest pack.
- Smallest pack.
- Shared dependency size.
- Duplicate asset size.
- Remaining platform capacity.
- Assets missing from the packaging plan.
- Estimated update impact.

Fail packaging validation when verified platform limits are exceeded.

Use deterministic scripts rather than model reasoning for repetitive packing calculations.

---

# 12. GOOGLE PLAY ASSET DELIVERY — ANDROID

Implement a production-ready Android provider using Google Play Asset Delivery.

Use current officially supported Play Asset Delivery libraries.

Integrate with Flutter using an appropriate native bridge, such as Kotlin Platform Channels or an existing maintained solution that satisfies the requirements.

## 12.1 Install-time assets

Include essential resources required for immediate first launch.

Suggested content:

- Core audio engine resources.
- Starter environmental sounds.
- Starter music.
- Basic Living Worlds.
- Basic Sound Journeys.
- Basic Infinite Music resources where practical.
- Essential artwork.
- Essential onboarding assets.

Target approximately 100–150 MB of compressed starter content initially.

Measure actual download and installation sizes.

Do not enforce the target at the expense of first-session quality.

The application must provide meaningful playback without requiring an additional asset pack download.

## 12.2 Fast-follow assets

Use fast-follow delivery selectively.

Potential candidates:

- Frequently used supplementary sounds.
- Additional free music.
- Common shared acoustic resources.

Do not automatically download large optional libraries.

Respect user storage and mobile data.

Avoid downloading hundreds of megabytes merely because the application has been installed.

## 12.3 On-demand assets

Use on-demand delivery for:

- Optional music collections.
- Premium music collections.
- Advanced environmental audio.
- Fantasy worlds.
- Science-fiction worlds.
- ASMR collections.
- Advanced Living Worlds.
- Infinite Music expansions.
- Advanced Sound Journeys.
- Visual Worlds.

Request a pack only when required or explicitly selected by the user.

## 12.4 Native integration

Implement:

- Pack availability checks.
- Pack request operations.
- Pack state observation.
- Actual download progress.
- Pack location resolution.
- Download failure handling.
- Network-related status handling.
- User confirmation flows required by Google Play.
- Pack removal where supported.
- Cancellation where supported.
- Application update handling.
- Asset location refresh.
- Recovery after process termination.

Use current official APIs.

Do not assume asset locations are permanent.

Do not copy entire installed packs into another application directory unless technically necessary.

Avoid doubling local storage usage.

---

# 13. ANDROID BUILD PIPELINE

Automate Android asset pack generation.

The pipeline must generate:

- Asset pack modules.
- Gradle configuration.
- Delivery mode configuration.
- Asset directory structures.
- Platform-specific content mappings.
- Pack validation reports.
- Android App Bundle configuration.

Use stable, valid pack names.

Verify:

- Per-pack size limits.
- Total application size limits.
- Install-time limits.
- On-demand limits.
- Maximum pack count.
- Compressed download size.
- Platform eligibility.

Produce release-ready Android App Bundles.

Do not manually configure dozens of Gradle modules for every content release.

Provide deterministic scripts that can regenerate the packaging configuration.

Integrate with existing Flutter build workflows.

Preserve ordinary local development builds.

---

# 14. ANDROID CONTENT UPDATE STRATEGY

Google Play Asset Delivery content is associated with application bundle releases.

Design around this constraint.

When adding or updating Android content:

1. Approve new audio and visual assets.
2. Update the shared content registry.
3. Generate the Android catalog.
4. Rebuild affected asset packs.
5. Validate the complete bundle.
6. Increment the application version code.
7. Build a new AAB.
8. Run automated release checks.
9. Publish through the appropriate Google Play release track.
10. Verify installed content behavior after updating.

Do not claim that Android asset packs can be independently updated outside the supported Google Play application release mechanism.

Optimize pack stability to reduce unnecessary update impact.

Avoid reorganizing all existing packs whenever a new collection is added.

Preserve stable pack identifiers whenever possible.

Use Google Play's supported update and patching behavior rather than implementing a custom patch distribution server.

Document how previously downloaded packs behave during application updates.

Handle temporary asset unavailability gracefully.

---

# 15. APPLE-HOSTED BACKGROUND ASSETS

Implement an Apple content provider using Apple-hosted Background Assets on supported operating systems.

Use the current official managed asset pack APIs and Xcode tooling.

Do not implement a custom HTTP download server as a substitute.

Use Swift for native integration where required.

Bridge the native provider into Flutter.

Verify:

- Minimum supported OS versions.
- Required Xcode version.
- Required SDK version.
- Required application capabilities.
- Required entitlements.
- Background extension requirements.
- App Group requirements.
- Managed asset pack APIs.
- App Store Connect configuration.
- Supported asset pack testing workflows.

Use runtime availability checks.

Do not invoke unavailable APIs on older operating system versions.

---

# 16. APPLE DELIVERY MODES

Use officially supported Apple asset delivery policies.

## Essential assets

Use only for content genuinely required before normal application usage.

Keep essential assets reasonably small.

Do not block first launch on the entire music library.

## Prefetch assets

Use selectively for commonly needed supplementary content.

Avoid unnecessarily large automatic downloads.

## On-demand assets

Use for:

- Music collections.
- Premium audio.
- Environmental sound packs.
- Advanced Living Worlds.
- Sound Journeys.
- Infinite Music.
- Spatial resources.
- Visual Worlds.

Request and manage these resources through the supported Background Assets mechanisms.

Respect operating system scheduling and download restrictions.

Do not promise exact background download completion times.

---

# 17. APPLE ASSET PACK BUILD PIPELINE

Create automated tooling for:

- Apple asset pack generation.
- Asset pack manifests.
- Stable pack identifiers.
- Pack versions.
- Platform-specific content mappings.
- Asset pack archives.
- Size validation.
- Dependency validation.
- Upload preparation.
- Release validation.

Investigate the current official command-line tooling and App Store Connect automation capabilities.

Use supported tooling only.

Do not invent unsupported upload APIs.

Where official automation is unavailable, generate ready-to-upload artifacts and provide concise owner-facing upload instructions.

The pipeline should reuse the same approved source assets used for Android.

Do not maintain duplicate production libraries.

---

# 18. APPLE INDEPENDENT CONTENT RELEASES

Apple-hosted Background Assets may support publishing updated asset packs independently from a new application build.

Use this capability where officially supported.

Design a compatible content release system.

Support:

- New music collections.
- Updated environmental recordings.
- Improved audio mastering.
- New Living Worlds.
- New Sound Journeys.
- New Infinite Music arrangements.
- New artwork.
- New compatible Visual Worlds.
- Seasonal content.

Remote asset packs must contain data and media, not executable application code.

Do not use asset delivery to bypass App Store review.

## 18.1 Content discovery

Investigate the official mechanisms for:

- Discovering available managed asset packs.
- Checking pack versions.
- Discovering newly published content.
- Requesting updated packs.
- Resolving updated content metadata.

Do not assume that newly uploaded packs are automatically discoverable by existing application versions.

Design the catalog around actual supported discovery behavior.

If existing application versions cannot discover arbitrary new pack identifiers, use an approved strategy involving known pack identifiers and compatible catalog updates.

A possible strategy is a versioned catalog asset pack, but implement it only after confirming that the official APIs support the required update and discovery behavior.

## 18.2 Compatibility

Every independently updated content release must specify:

- Minimum application version.
- Catalog schema version.
- Content release version.
- Required audio engine capabilities.
- Required visual engine capabilities.
- Required asset dependencies.

Reject unsupported content definitions.

If new content requires new application functionality, release a compatible application update.

## 18.3 Release safety

Ensure that newly published metadata does not expose content whose required packs are not yet available.

Account for independent review and publication timing.

Preserve the previous compatible catalog when a new release is incomplete.

Document the actual publication sequence.

Do not claim cross-pack atomic publication unless the platform explicitly guarantees it.

---

# 19. OLDER IOS FALLBACK

Support older iOS versions according to the existing deployment target.

Apple-hosted Background Assets must be enabled only on supported operating system versions.

For older versions:

- Use curated bundled content.
- Provide immediate offline playback.
- Preserve core mixing functionality.
- Preserve basic Sleep, Focus, and Calm experiences.
- Preserve user-created projects.
- Preserve supported local audio processing.
- Allow personal audio imports where supported.

Do not introduce an external usage-based hosting service as a fallback.

Do not invest in deprecated On-Demand Resources unless current official documentation demonstrates a compelling, sustainable reason and the owner explicitly approves it.

## 19.1 Subscription fairness

Do not advertise unavailable downloadable content to older iOS users as if it were accessible.

Clearly communicate the available library before purchase.

Ensure that subscription value is accurately represented for the user's operating system.

If older operating systems cannot receive sufficient premium content, evaluate:

- A larger bundled premium library.
- A restricted subscription offering.
- Disabling new subscription purchases on unsupported configurations where appropriate.
- Raising the minimum supported OS version as a separate owner-approved decision.

Do not silently raise the minimum supported OS version.

Do not strand existing subscribers.

Document the recommended compatibility strategy.

---

# 20. MACOS SUPPORT

Investigate Apple-hosted Background Assets availability for macOS.

Verify:

- Supported macOS versions.
- Mac App Store distribution requirements.
- Required capabilities.
- Supported asset pack behavior.
- Subscription support.
- App sandbox restrictions.

Where supported, reuse the Apple asset provider architecture.

Where unsupported, use bundled content.

Do not introduce external hosting.

Support desktop-appropriate interfaces:

- Sidebar navigation.
- Keyboard shortcuts.
- Mouse interactions.
- Resizable windows.
- Storage management.
- Background audio.
- Fullscreen ambient display.

Do not assume that every iOS capability automatically works on macOS.

---

# 21. WINDOWS SUPPORT

Windows must remain independent of usage-based external hosting.

Use bundled content as the initial distribution strategy.

Evaluate current Microsoft Store packaging limits and supported distribution mechanisms.

Provide a curated Windows library containing:

- Core environmental sounds.
- Music.
- Living Worlds.
- Sound Journeys.
- Infinite Music.
- Spatial audio resources.
- Visual Worlds.

Where practical, support local content pack imports.

Local pack imports must use validated, documented formats.

Do not download imported packs from unauthorized third-party sources.

Do not expose an external content URL as a hidden fallback.

If the complete library exceeds practical installer size limits, document the available alternatives and request an owner decision.

Do not silently introduce paid infrastructure.

---

# 22. WEB SUPPORT

Web must initially use a curated starter library.

Do not deploy the entire multi-gigabyte Sonvella content library to a usage-based hosting service.

Support:

- Browser-compatible audio.
- Basic soundscape mixing.
- Basic music playback.
- Local preferences.
- Basic Sleep, Focus, and Calm experiences.
- Supported local visual effects.
- Browser-compatible local imports.
- Offline caching where supported.

Investigate:

- Web Audio API.
- AudioWorklet.
- IndexedDB.
- Cache Storage.
- Service workers.
- Browser storage quotas.
- Browser storage eviction.
- Autoplay restrictions.
- Background playback restrictions.

Do not claim permanent offline storage on Web.

Clearly distinguish the Web starter experience from the full mobile experience.

Do not introduce paid Web hosting without owner authorization.

If suitable existing static hosting is unavailable, prepare the Web build without deploying it.

---

# 23. CONTENT CATALOG ARCHITECTURE

Maintain a unified content catalog.

The catalog must be generated from the authoritative content registry.

Support:

- Root catalog.
- Category manifests.
- Collection definitions.
- Platform availability mappings.
- Pack dependency definitions.
- Localized metadata.
- Content release information.
- Minimum application version.
- Content compatibility requirements.

Android catalogs should be associated with compatible application releases.

Apple catalogs may support independent updates through approved managed asset pack mechanisms.

Bundled platforms should use locally packaged catalogs.

Avoid maintaining incompatible catalog formats across platforms.

Use a shared schema with platform-specific availability fields.

## 23.1 Local discovery

Users should be able to browse available content before downloading large audio packs.

Keep essential catalog metadata compact.

Include lightweight thumbnails where appropriate.

Avoid requiring a 200 MB music pack download merely to display its title and artwork.

Use separate lightweight metadata or artwork packs where beneficial and supported.

## 23.2 Catalog validation

Validate:

- Schema.
- Asset identifiers.
- Pack references.
- Dependencies.
- Platform compatibility.
- Content versions.
- Required files.
- Entitlement metadata.

Preserve the last known compatible catalog when validation fails.

Use platform distribution integrity guarantees appropriately.

Retain content hashing for deduplication, build validation, and corruption detection.

Use additional manifest signing only where justified by the threat model.

Do not introduce unnecessary custom cryptography merely because the previous R2 architecture used signed remote manifests.

---

# 24. LOCAL CONTENT RESOLVER

Implement a unified local content resolver.

Resolution order should generally be:

1. Existing valid local or store-managed asset.
2. Bundled asset.
3. Available downloaded platform asset pack.
4. Request the required platform asset pack.
5. Report content unavailable on the current platform.

Adapt the resolution order to actual provider capabilities.

The resolver must support:

- Logical asset identifiers.
- Asset versions.
- Platform-specific paths.
- Shared dependencies.
- Quality variants.
- Content replacements.
- Deprecated content.
- Missing files.
- Asset pack updates.
- Asset pack removal.

The audio engine must receive an appropriate local resource handle, path, stream, or file descriptor.

Do not require every platform resource to be copied into a normal filesystem path.

Use the most efficient supported access mechanism.

Avoid unnecessary duplicate storage.

---

# 25. CONTENT DEPENDENCY GRAPH

Many Sonvella experiences require multiple assets.

A Living World may depend on:

- Base ambience.
- Environmental textures.
- Localized sound sources.
- Random event recordings.
- Music.
- Acoustic impulse responses.
- HRTF resources.
- Artwork.
- Visual layers.

An Infinite Music experience may depend on:

- Instrument samples.
- Music stems.
- Chord definitions.
- Arrangement rules.
- Transition resources.
- Acoustic processing resources.

Implement a dependency graph.

Before requesting an experience:

- Resolve required logical assets.
- Resolve optional assets.
- Identify corresponding platform packs.
- Identify already available packs.
- Deduplicate shared dependencies.
- Calculate additional download size where possible.
- Request only missing required packs.
- Track aggregate progress.
- Verify availability before playback.

Do not download the same shared asset multiple times merely because different experiences reference it.

Where pack-level granularity prevents perfect deduplication, optimize the pack layout and report the actual limitation.

---

# 26. DOWNLOAD MANAGER

Create a unified, premium-quality Download Manager.

Support:

- Downloading collections.
- Downloading albums.
- Downloading required content packs.
- Downloading Living Worlds.
- Downloading Sound Journeys.
- Downloading Infinite Music resources.
- Downloading Visual Worlds.
- Downloading all supported content.
- Download queue management.
- Download priority.
- Actual progress.
- Retry.
- Cancellation where supported.
- Removal where supported.
- Background downloading where supported.
- Network-related preferences where supported.
- Storage requirement previews.
- Recovery from interrupted operations.

Do not expose unsupported controls.

For example:

- Do not show a functional pause button if the platform does not support pausing that download.
- Do not promise that a canceled download preserves partial data unless verified.
- Do not claim that a downloaded pack will never be removed by the operating system.
- Do not claim exact per-track download sizes when delivery occurs at pack granularity.

## 26.1 Download states

Support explicit states:

- Not downloaded.
- Queued.
- Resolving dependencies.
- Waiting for network.
- Waiting for user confirmation.
- Downloading.
- Installing.
- Verifying where applicable.
- Ready.
- Update available.
- Updating.
- Failed.
- Unavailable.
- Removing.

Map native platform states accurately.

Do not fabricate progress.

## 26.2 Download granularity

Users may select an individual music track, but the platform may require downloading its containing asset pack.

Clearly communicate the actual required download.

Example:

- Selected track: Moonlit Memories.
- Required collection: Moonlit Piano.
- Additional download: 48 MB.
- Includes: 12 music tracks.

Do not misleadingly present the download as a single 8 MB track if the actual required pack is substantially larger.

---

# 27. PLAYBACK STRATEGY

Sonvella must remain local-first.

Native store asset delivery is primarily a content download mechanism, not an ordinary music streaming CDN.

Do not assume direct progressive streaming from Google Play or Apple-hosted asset URLs.

For unavailable content:

- Resolve required packs.
- Present a polished download experience.
- Wait for required resources to become available.
- Start playback once the resources are ready.

For already available content:

- Start playback immediately.
- Avoid unnecessary network requests.
- Avoid re-requesting available packs.

For complex experiences:

- Ensure required dependencies are ready.
- Prepare audio resources asynchronously.
- Avoid blocking real-time audio callbacks.
- Preserve sample-accurate synchronization.
- Preserve seamless loops.

Do not introduce a hidden streaming backend.

## 27.1 Offline playback

When offline:

- Display available local content.
- Allow eligible music playback.
- Allow soundscape mixing.
- Allow Living Worlds with available dependencies.
- Allow Infinite Music with available resources.
- Allow Sound Journeys with available resources.
- Allow local rituals and timers.
- Allow user-created projects to be edited.

Clearly identify unavailable downloadable content.

Do not display endless loading indicators.

---

# 28. AUDIO QUALITY — PRESERVE AUDIO QUALITY OVERHAUL V2

The new storage architecture must not reduce Sonvella's audio quality.

Do not compensate for unrealistic audio by adding excessive reverb or artificial spatial effects.

Preserve all approved requirements for:

- Natural sound realism.
- Realistic environmental variation.
- High-quality source recordings.
- AI-assisted music production.
- Musical composition quality.
- Professional mastering.
- Stereo imaging.
- Spatial positioning.
- Acoustic depth.
- Dynamic range.
- Seamless loops.
- Transient preservation.
- Noise control.
- Appropriate frequency balance.
- Subjective listening review.

Use AI freely during content production where licensing and owner-approved cost constraints permit.

Prefer local AI tools and reusable production pipelines.

Do not generate thousands of low-quality assets merely to populate asset packs.

Do not regenerate previously approved assets unnecessarily.

---

# 29. AUDIO FORMATS AND ENCODING

Keep production masters separate from distributable assets.

## Production masters

Use appropriate formats such as:

- WAV 24-bit.
- FLAC.
- Original multichannel recordings.
- Original stems.
- MIDI projects.
- Instrument projects.

## Distribution formats

Evaluate:

- AAC-LC.
- Opus.
- FLAC for selected content where justified.
- Other officially supported formats.

Potential starting points:

- Music: AAC around 256 kbps or perceptually comparable alternatives.
- Environmental audio: approximately 96–192 kbps depending on source complexity.
- ASMR and detailed stereo recordings: higher quality where listening tests justify it.
- Procedural noise: generated locally when appropriate.

These are evaluation ranges, not mandatory settings.

Select encoding parameters through actual listening tests.

Validate:

- Android decoding.
- Apple decoding.
- Windows decoding.
- Browser decoding.
- Seeking.
- Gapless playback.
- Encoder delay.
- Decoder padding.
- Sample-accurate looping.
- Stem synchronization.
- Spatial audio compatibility.

Do not assume Opus or another codec works identically across all playback engines and operating systems.

---

# 30. SPATIAL AUDIO AND ACOUSTIC RESOURCES

Preserve the approved spatial audio architecture.

Store appropriate resources in dedicated shared packs when beneficial.

Resources may include:

- HRTF datasets.
- Acoustic impulse responses.
- Room presets.
- Spatial metadata.
- Environmental acoustic profiles.
- Reverb resources.

Verify redistribution rights for every dataset.

Do not duplicate large impulse response libraries across multiple content packs.

Distinguish:

- Ordinary stereo playback.
- Stereo panning.
- Distance attenuation.
- Binaural headphone rendering.
- HRTF-based spatial rendering.
- Multichannel audio.
- Platform-specific spatial audio capabilities.

Do not label simple stereo panning as true surround sound.

Do not require special headphones for ordinary Sonvella playback.

Provide appropriate headphone and speaker rendering modes where implemented.

All spatial processing must remain local.

---

# 31. SUBSCRIPTION AND ENTITLEMENTS

Preserve Sonvella's subscription model.

No advertisements.

Use:

- Google Play Billing on Android.
- StoreKit on Apple platforms.
- Appropriate approved purchase mechanisms on other platforms.

Do not introduce a proprietary subscription server.

Create a unified entitlement abstraction.

Support relevant platform-provided states:

- Free.
- Premium active.
- Trial active.
- Purchase pending.
- Premium expired.
- Grace period.
- Billing retry.
- Revoked.
- Refunded.
- Unknown.
- Requires verification.

Do not fabricate successful purchases.

Do not use a simple editable local boolean as the sole entitlement mechanism.

## 31.1 Premium downloads

Before requesting a premium-only pack through the official application:

- Check the applicable entitlement.
- Verify content availability.
- Present the actual required download.
- Request the pack if access is permitted.

Where free and premium assets share a pack, enforce access at the logical asset level.

Avoid duplicating common resources solely to separate free and premium content.

## 31.2 Premium playback

Verify entitlement before premium playback.

Do not assume that the presence of a downloaded asset grants premium access.

Store-managed asset delivery does not automatically enforce Sonvella's subscription rules.

## 31.3 Offline entitlement policy

Support legitimate offline premium listening using platform-provided evidence and a documented policy.

Account for:

- Last verified purchase information.
- Available subscription expiration information.
- Platform verification limitations.
- Device clock changes.
- Network unavailability.
- Revocation detection limitations.

Do not invent expiration information that the platform does not provide.

Do not grant indefinite premium access solely because the device remains offline.

Do not unnecessarily interrupt legitimate listening.

Document the security and usability tradeoffs of backend-free entitlement verification.

## 31.4 Expired subscriptions

When premium access expires:

- Preserve user-created soundscapes.
- Preserve favorites.
- Preserve rituals.
- Preserve journals.
- Preserve custom Sound Journeys.
- Preserve user-imported audio.
- Preserve project metadata.
- Lock unavailable premium playback.
- Allow renewal.
- Allow removal of downloaded premium content where supported.

Do not automatically delete all premium packs merely because a subscription expires.

---

# 32. PREMIUM CONTENT SECURITY

Do not misrepresent native store asset delivery as strong DRM.

The following limitations must be documented:

- Store-managed asset packs may be accessible to modified clients.
- Downloaded audio may potentially be extracted.
- Client-side entitlement checks may potentially be bypassed.
- Native asset delivery is not automatically subscription-aware.
- Backend-free verification cannot provide all guarantees of server-side verification.
- Offline revocations may not be detected immediately.

Implement reasonable protection.

Do not spend excessive development effort on ineffective custom DRM.

Do not introduce external authentication or encryption-key servers.

Do not embed administrative store credentials in the application.

Preserve the original requirement of no proprietary backend.

---

# 33. STORAGE MANAGEMENT

Create a comprehensive Downloads & Storage interface.

Display available information about:

- Application size.
- Bundled content.
- Downloaded music.
- Downloaded environmental audio.
- Downloaded Infinite Music resources.
- Downloaded Visual Worlds.
- Shared resources.
- Temporary cache.
- User-imported audio.
- User-created data.
- Available device storage.

Use actual platform-provided storage information where available.

Distinguish measured values from estimates.

Support:

- Removing selected packs.
- Removing downloaded collections.
- Removing unused optional content.
- Reviewing large downloads.
- Reviewing downloaded content.
- Clearing application-managed temporary cache.
- Reviewing pinned offline content.

Respect platform-specific removal capabilities.

Do not manually delete store-managed files using unsupported filesystem operations.

Do not delete user-created content during cache cleanup.

Do not delete user-imported audio without explicit user confirmation.

Do not remove currently playing dependencies.

## 33.1 Shared dependencies

When removing a collection:

- Preserve packs required by other retained collections where appropriate.
- Preserve active playback resources.
- Preserve pinned content.
- Explain shared storage usage.

Where platform pack granularity prevents removing individual tracks, clearly explain that the containing pack must be removed as a unit.

---

# 34. USER EXPERIENCE AND VISUAL DESIGN

The new delivery architecture must feel like a natural part of Sonvella.

Users should not need to understand Google Play Asset Delivery or Apple Background Assets.

Preserve Sonvella's premium visual identity.

Implement:

- Beautiful collection artwork.
- Contextual download actions.
- Smooth progress animations.
- Shared-element transitions where appropriate.
- Animated download completion.
- Meaningful loading states.
- Responsive layout.
- Accessible progress descriptions.
- Appropriate haptic feedback.
- Reduced-motion support.
- Dark and light appearance where approved.
- Consistent typography.
- High-quality empty states.
- Clear error recovery.

Support relevant gestures:

- Swipe actions.
- Long-press contextual menus.
- Multi-selection.
- Drag interactions where appropriate.
- Smooth navigation transitions.
- One-tap collection downloads.

Do not create generic developer-oriented download screens.

Do not expose raw pack identifiers to ordinary users.

Do not allow animations to interfere with audio processing.

---

# 35. COLLECTION DOWNLOAD PREVIEW

Before requesting a substantial download, present useful information.

Include:

- Collection name.
- Artwork.
- Number of music tracks or sounds.
- Required content packs.
- Total collection size where available.
- Additional required download size where available.
- Already available content.
- Selected quality variant if applicable.
- Available storage.
- Network restrictions.
- Premium requirements.

Distinguish:

- Total logical collection size.
- Actual additional pack download size.
- Installed storage size.
- Estimated compressed transfer size.

Do not present inaccurate byte-level precision when the platform only provides estimates.

Provide clear confirmation for large downloads.

Avoid unnecessary confirmation dialogs for small ordinary downloads.

---

# 36. LIBRARY AND DISCOVERY

Integrate bundled and downloadable content into one unified library.

Support:

- All available content.
- Downloaded content.
- Favorites.
- Recently played.
- New releases.
- Free content.
- Premium content.
- Music genres.
- Environmental categories.
- Living Worlds.
- Sound Journeys.
- Infinite Music.
- Visual Worlds.
- Offline-ready experiences.

Use local catalog metadata for search.

Support:

- Local full-text search.
- Genre filtering.
- Mood filtering.
- Duration filtering.
- Content type filtering.
- Offline availability filtering.
- Download status filtering.
- Premium filtering.
- Local sorting.

Do not require a remote search API.

Ensure unavailable platform-specific content is accurately labeled or omitted where appropriate.

---

# 37. SETTINGS, ONBOARDING, AND HOW TO USE

Integrate content delivery into the existing Settings architecture.

Create or update:

- Downloads & Storage.
- Audio Quality.
- Offline Listening.
- Network Preferences.
- Content Updates.
- Subscription.
- Restore Purchases.
- Help & Support.
- How to Use.

Expose only settings that are actually supported on the current platform.

Explain:

- How to download music.
- How to download complete collections.
- How to listen offline.
- How to manage storage.
- Why some experiences require multiple packs.
- Why an individual track may require downloading a collection.
- How subscription access works.
- How content updates work.
- Platform-specific content limitations.

Update onboarding.

Allow users to experience starter content immediately.

Do not force users to download the entire library during onboarding.

Do not force an internet connection merely to complete basic onboarding.

Do not introduce aggressive subscription prompts.

---

# 38. BACKUP AND RESTORE

Do not include all store-delivered audio in ordinary backups.

Store-delivered content should generally be obtained again through the appropriate platform mechanism.

Back up:

- User preferences.
- Favorites.
- Custom soundscapes.
- Custom Sound Journeys.
- Custom rituals.
- Listening history where approved.
- User-defined spatial configurations.
- Logical asset references.
- Optional download inventory.
- User-imported audio when explicitly selected.

Preserve stable logical asset identifiers.

During restore:

- Restore user data.
- Resolve logical asset references.
- Identify missing packs.
- Identify unavailable platform content.
- Offer appropriate recovery.
- Preserve unresolved references.
- Avoid silently discarding projects.

Do not assume that content available on Android is necessarily available on every Apple or desktop configuration.

Do not claim cross-platform subscription restoration without verified support.

---

# 39. PRODUCTION ASSET STORAGE

Keep valuable production materials on the development workstation and appropriate owner-managed backups.

Store:

- Original recordings.
- AI generation outputs.
- WAV masters.
- FLAC masters.
- Original stems.
- MIDI files.
- Instrument projects.
- Uncompressed artwork.
- Generation prompts.
- Model information.
- Generation seeds.
- License evidence.
- Subjective listening reports.
- Technical analysis reports.
- Rejected candidates.

Do not include these materials in application distribution unless explicitly required and licensed.

Distribute only approved optimized assets.

Do not upload:

- AI model weights.
- Raw instrument libraries.
- Unlicensed recordings.
- Rejected music.
- Private development notes.
- Administrative credentials.
- Unnecessary production masters.

---

# 40. AUTOMATED CONTENT PRODUCTION TOOLCHAIN

Create or update reusable tools.

Suggested operations:

- scan_assets
- validate_audio
- validate_licenses
- analyze_audio_quality
- encode_audio
- encode_music
- process_artwork
- generate_metadata
- calculate_hashes
- deduplicate_assets
- resolve_dependencies
- build_content_catalog
- optimize_asset_packs
- build_android_asset_packs
- build_apple_asset_packs
- build_bundled_content
- validate_platform_limits
- compare_content_releases
- estimate_update_impact
- build_release_artifacts
- generate_release_notes
- generate_license_attributions

Use existing project tooling where appropriate.

Prefer deterministic scripts.

Support:

- Dry-run mode.
- Incremental builds.
- Parallel processing.
- Resumable jobs.
- Content hashing.
- Approved asset reuse.
- Structured logs.
- Compact summaries.
- Error recovery.
- Reproducible outputs.

Do not manually process thousands of assets through model reasoning.

Do not repeatedly encode unchanged assets.

Do not repeatedly regenerate approved music.

Do not duplicate the complete production library for each platform.

Use a shared source registry and generated distribution outputs.

---

# 41. CONTENT QUALITY AND LICENSE GATES

Do not package an asset unless:

- Technical validation passes.
- Redistribution rights are verified.
- Metadata is complete.
- Required dependencies exist.
- Production approval status permits release.
- Subjective listening review is complete where required.

Respect Audio Quality Overhaul V2.

Validate:

- Clipping.
- Unwanted distortion.
- DC offset.
- Excessive silence.
- Loop discontinuities.
- Unexpected channel imbalance.
- Duplicate recordings.
- Incorrect duration.
- Broken media files.
- Invalid metadata.
- Missing license information.
- Missing attribution.
- Incompatible formats.

Automated audio analysis is not a substitute for human listening.

Do not mark subjective listening review as complete merely because a script passed.

If the owner must approve benchmark tracks, prepare a compact review collection and continue independent implementation work.

---

# 42. CONTENT RELEASE MANAGEMENT

Support a sustainable subscription content strategy.

Possible release cadence:

- Weekly or biweekly music collections.
- Monthly Living Worlds.
- Seasonal soundscapes.
- New Infinite Music arrangements.
- New Sound Journeys.
- New Visual Worlds.
- Curated Sleep collections.
- Curated Focus collections.
- Fantasy expansions.
- Science-fiction expansions.

These are suggested editorial schedules, not mandatory publication promises.

## Android

Batch content releases into appropriate application updates.

Avoid unnecessary application updates for every individual track.

Generate release notes automatically from approved content changes.

## Apple

Use independently publishable asset pack updates where supported.

Coordinate catalog and pack compatibility.

## Windows and Web

Update bundled content through the appropriate application or static build release process.

Do not introduce external hosting merely to match mobile content update frequency.

---

# 43. PLATFORM CONTENT CAPABILITY MATRIX

Maintain an authoritative capability matrix.

Track for every supported platform and OS version:

- Bundled content.
- On-demand content.
- Background downloads.
- Download cancellation.
- Pack removal.
- Independent content updates.
- Offline playback.
- Subscription purchases.
- Restore purchases.
- Premium offline access.
- Spatial audio.
- Infinite Music.
- Living Worlds.
- Visual Worlds.
- User imports.
- Backup and restore.

Use statuses:

- Supported and verified.
- Implemented but unverified.
- Partially supported.
- Unsupported.
- Blocked.
- Requires owner decision.

Do not display unsupported functionality as available.

Do not claim feature parity without evidence.

---

# 44. ERROR HANDLING AND RESILIENCE

Handle:

- No internet connection.
- Slow internet connection.
- Missing Google Play services.
- Application not installed through Google Play.
- Unsupported Apple operating system versions.
- Missing asset packs.
- Download failures.
- User cancellation.
- Insufficient storage.
- Platform-managed asset eviction.
- Interrupted downloads.
- Application termination.
- Device restart.
- Application updates.
- Asset pack updates.
- Incompatible content catalogs.
- Corrupted local assets.
- Subscription expiration.
- Purchase verification failures.
- Store unavailability.

Provide meaningful user-facing messages.

Offer appropriate recovery actions.

Preserve bundled and valid local playback when store services are unavailable.

Do not allow a failed optional content download to make the entire application unusable.

---

# 45. LOCAL DEVELOPMENT AND TESTING

Do not require uploading a new store build for every development iteration.

Implement a local development content provider.

Support:

- Local asset directories.
- Generated test catalogs.
- Local simulated asset packs.
- Deterministic pack state simulations.
- Failure simulation.
- Progress simulation for development tests.
- Storage pressure simulation.
- Content version migration tests.

Development simulations must be clearly isolated from production.

Never report simulated store downloads as verified production functionality.

## Android testing

Investigate and use appropriate official mechanisms:

- Local asset delivery testing.
- Bundletool.
- Internal app sharing.
- Internal testing tracks.
- Real Google Play delivery tests.

Verify the difference between locally installed test bundles and actual Google Play-managed delivery.

## Apple testing

Use officially supported mechanisms for:

- Local development.
- Asset pack testing.
- Background asset testing.
- TestFlight where supported.
- Real App Store Connect-hosted asset pack validation.

Do not assume that simulator success guarantees physical device success.

Document any testing steps requiring an actual developer account or store upload.

---

# 46. PERFORMANCE REQUIREMENTS

Measure:

- Application startup.
- First playback latency.
- Catalog loading.
- Local search.
- Pack availability checks.
- Download startup.
- Asset installation.
- Audio preparation.
- Memory usage.
- Disk usage.
- CPU usage.
- Battery consumption.
- Background playback.
- Background downloading.
- Multi-layer playback.
- Spatial processing.
- Infinite Music processing.
- Living World stability.

Ensure that:

- Downloads do not block the UI thread.
- Asset preparation does not block real-time audio callbacks.
- File hashing does not interrupt playback.
- Content catalog parsing remains efficient.
- Audio decoding is appropriately scheduled.
- Visual animations remain smooth.
- Large libraries remain responsive.
- Background activity respects platform restrictions.

Target premium-quality motion and interaction performance.

Measure actual performance rather than relying on assumptions.

---

# 47. SCALE TESTING

Validate the architecture using synthetic catalogs representing:

- 600 assets.
- 1,000 assets.
- 2,500 assets.
- 5,000 assets.
- 10,000 assets.
- 20,000 assets.

Test:

- Catalog generation.
- Search.
- Filtering.
- Pack optimization.
- Dependency resolution.
- Pack mapping.
- Storage accounting.
- Content migration.
- Update impact.
- UI responsiveness.
- Memory consumption.

Synthetic assets must never be included in production content.

Do not generate thousands of real music tracks merely to validate metadata scalability.

Use deterministic synthetic metadata and appropriately sized test fixtures.

---

# 48. TESTING REQUIREMENTS

Create comprehensive automated tests.

## Unit tests

- Catalog parsing.
- Stable asset identifiers.
- Platform pack mappings.
- Dependency resolution.
- Availability calculation.
- Storage accounting.
- Entitlement rules.
- Download state transitions.
- Pack optimization.
- Content version resolution.
- Migration rules.
- Platform capability reporting.

## Integration tests

- First launch offline.
- Bundled playback.
- Optional pack download.
- Interrupted download.
- Download failure recovery.
- Shared dependencies.
- Pack removal.
- Application restart.
- Application update.
- Content update.
- Premium access.
- Expired subscription.
- Offline premium access.
- Restore purchases.
- Backup and restore.
- Unsupported platform fallback.

## Build pipeline tests

- Android asset pack generation.
- Apple asset pack generation.
- Pack size validation.
- Pack count validation.
- Duplicate detection.
- Missing dependency detection.
- Invalid license rejection.
- Invalid metadata rejection.
- Incremental builds.
- Stable pack identifiers.
- Reproducible packaging.
- Release compatibility.

## Physical device validation

Test actual supported devices when available.

Do not fabricate results.

Mark store-hosted delivery as unverified until an actual supported distribution test has succeeded.

---

# 49. COST AND INFRASTRUCTURE VALIDATION

The purpose of this architecture is to eliminate unexpected usage-based content hosting bills.

Verify that production builds do not depend on:

- R2.
- Cloudflare Workers.
- S3-compatible external buckets.
- Paid CDN services.
- Paid remote databases.
- Paid runtime AI APIs.
- Custom hosted download servers.

Create an infrastructure dependency audit.

Document:

- Required developer account fees.
- Applicable store commissions.
- Store-hosted content delivery terms.
- Platform-specific eligibility.
- Platform-specific storage limits.
- Optional owner-approved services.
- Any unresolved potential costs.

Do not claim that operating Sonvella has absolutely no cost.

The specific objective is to avoid metered external content storage and bandwidth charges.

Do not activate a service that can generate usage-based bills without explicit owner approval.

---

# 50. STORE RELEASE AUTOMATION

Create reusable release tooling.

## Android release output

Generate:

- Release AAB.
- Asset pack inventory.
- Content catalog.
- Pack size report.
- Application size report.
- Content change summary.
- License attribution report.
- Release notes.
- Test summary.

## Apple release output

Generate:

- Application archive where applicable.
- Asset pack archives.
- Asset pack manifests.
- Pack version report.
- Content catalog.
- Compatibility report.
- License attribution report.
- Content release notes.
- Upload instructions.
- Test summary.

Support official automation where available.

Do not upload to production without owner authorization.

Do not publish unapproved audio.

Do not fabricate successful uploads.

If store credentials or signing identities are unavailable, prepare all possible local artifacts and continue independent work.

---

# 51. OWNER-FACING SETUP GUIDES

Create concise, current setup documentation.

## Google Play guide

Explain:

1. Required Google Play Console configuration.
2. Required Android project configuration.
3. Asset pack generation.
4. AAB generation.
5. Local testing.
6. Internal testing.
7. Asset delivery validation.
8. Subscription configuration.
9. Release publication.
10. Future content updates.
11. Troubleshooting.

## Apple guide

Explain:

1. Required Apple Developer configuration.
2. Required Xcode and SDK versions.
3. Application capabilities.
4. Required entitlements.
5. Background Assets configuration.
6. Asset pack generation.
7. App Store Connect configuration.
8. Asset pack upload.
9. Asset pack review.
10. Testing.
11. Independent content updates where supported.
12. Subscription configuration.
13. Troubleshooting.

Use current official documentation.

Do not invent dashboard controls or upload workflows.

Clearly identify steps requiring owner intervention.

Do not request sensitive credentials in ordinary conversation.

---

# 52. REQUIRED DOCUMENTATION

Create or update authoritative project documentation.

Suggested files:

- STORE_HOSTED_CONTENT_ARCHITECTURE.md
- GOOGLE_PLAY_ASSET_DELIVERY.md
- APPLE_BACKGROUND_ASSETS.md
- PLATFORM_CONTENT_CAPABILITIES.md
- CONTENT_CATALOG_SCHEMA.md
- CONTENT_PACK_STRATEGY.md
- CONTENT_PACK_OPTIMIZER.md
- CONTENT_PRODUCTION_PIPELINE.md
- CONTENT_RELEASE_PROCESS.md
- CONTENT_STORAGE_POLICY.md
- DOWNLOAD_MANAGER_ARCHITECTURE.md
- OFFLINE_PLAYBACK_POLICY.md
- SUBSCRIPTION_ENTITLEMENT_POLICY.md
- CONTENT_SECURITY_MODEL.md
- CONTENT_MIGRATION_GUIDE.md
- CONTENT_TEST_REPORT.md
- INFRASTRUCTURE_COST_AUDIT.md
- IMPLEMENTATION_STATUS.md
- NEXT_ACTIONS.md
- KNOWN_LIMITATIONS.md

Reuse existing documentation where appropriate.

Do not create duplicate documents that contain conflicting decisions.

Mark previous Cloudflare R2 documentation as superseded or remove it from active architectural guidance.

Persist the new architectural decision in AGENTS.md.

---

# 53. IMPLEMENTATION PHASES

## Phase 0 — Audit and migration planning

- Inspect the existing repository.
- Identify Cloudflare-specific implementation.
- Identify reusable infrastructure.
- Verify current official platform documentation.
- Confirm platform eligibility.
- Confirm actual delivery limits.
- Define migration requirements.

## Phase 1 — Shared content foundation

- Stable asset identifiers.
- Authoritative registry.
- Content catalog.
- Platform mappings.
- Local content resolver.
- Dependency graph.

## Phase 2 — Packaging automation

- Asset size analysis.
- Pack optimization.
- Deduplication.
- Starter bundle generation.
- Android pack generation.
- Apple pack generation.
- Platform limit validation.

## Phase 3 — Android implementation

- Native PAD provider.
- Flutter integration.
- Download state handling.
- Asset resolution.
- Pack removal.
- Local testing.
- Store testing preparation.

## Phase 4 — Apple implementation

- Native Background Assets provider.
- Flutter integration.
- Managed asset packs.
- Download state handling.
- Catalog update strategy.
- Compatibility fallback.
- Store testing preparation.

## Phase 5 — Other platform providers

- Older iOS fallback.
- macOS support.
- Windows bundled content.
- Web starter library.
- Capability reporting.

## Phase 6 — Audio integration

- Local-first playback.
- Dependency preparation.
- Multi-layer playback.
- Spatial resources.
- Infinite Music.
- Living Worlds.
- Sound Journeys.

## Phase 7 — Subscription integration

- Native entitlement checks.
- Premium pack access.
- Premium playback.
- Offline entitlement policy.
- Expiration handling.
- Restore purchases.
- Platform-specific subscription limitations.

## Phase 8 — UI/UX

- Download Manager.
- Library integration.
- Storage management.
- Download previews.
- Settings.
- Onboarding.
- How to Use.
- Animations.
- Gestures.
- Accessibility.

## Phase 9 — Release automation

- Android AAB generation.
- Apple asset pack artifacts.
- Incremental builds.
- Content release reports.
- Store setup guides.
- Publication workflow.

## Phase 10 — Validation and polish

- Automated tests.
- Physical device tests where available.
- Store delivery tests where available.
- Offline tests.
- Scale tests.
- Performance profiling.
- Security review.
- Infrastructure cost audit.
- Release readiness.

Do not stop after creating the plan.

Implement actual functionality.

---

# 54. TOKEN OPTIMIZATION PROTOCOL

Apply the existing Token Optimization Protocol.

Execution time is not a concern.

Token consumption is important.

Preserve full product quality.

Prefer:

- Deterministic scripts.
- Batch processing.
- Incremental builds.
- Local computation.
- Content hashing.
- Deduplication.
- Reusable production pipelines.
- Targeted file inspection.
- Cached research.
- Structured logs.
- Compact summaries.
- Automated validation.
- Resumable jobs.

Do not repeatedly load complete asset catalogs into model context.

Do not repeatedly inspect unchanged files.

Do not repeatedly read large production logs.

Do not regenerate approved audio merely to test packaging.

Do not manually generate thousands of repetitive configuration records.

Use scripts to produce repetitive configuration.

Use deeper reasoning for:

- Platform architecture.
- Native integration.
- Audio engine integration.
- Subscription security.
- Complex dependency management.
- Content migration.
- Difficult debugging.
- Final quality audits.

Do not reduce feature scope merely to save tokens.

Do not skip testing merely to save tokens.

Use local execution time freely when it reduces unnecessary model reasoning.

Persist progress before context compaction or session termination.

---

# 55. ACCEPTANCE CRITERIA

The implementation is successful only when:

- Cloudflare R2 is no longer required.
- Cloudflare Workers are no longer required.
- No usage-based external content hosting is required.
- Google Play Asset Delivery is the primary Android content provider.
- Apple-hosted Background Assets is the primary supported Apple content provider.
- Unsupported operating systems receive an honest bundled-content fallback.
- The application provides meaningful immediate offline playback.
- Downloadable content is delivered through supported native store mechanisms.
- Available downloaded content can be played offline.
- Shared logical asset identifiers remain stable.
- Platform-specific asset mappings are generated automatically.
- Asset packs are generated automatically.
- Platform limits are validated automatically.
- Shared dependencies are handled correctly.
- Duplicate storage is minimized.
- Download states reflect actual platform behavior.
- Subscription entitlements are integrated.
- Premium security limitations are documented accurately.
- Existing user-created projects remain compatible.
- Audio quality remains consistent with Audio Quality Overhaul V2.
- Spatial audio remains local.
- Infinite Music remains local.
- Living Worlds remain local.
- Download management is polished.
- Storage management protects user-created content.
- Content releases are reproducible.
- Android content update requirements are documented.
- Apple independent update capabilities are verified before being advertised.
- Existing Sonvella functionality remains intact.
- Actual tests have been executed.
- Unverified platform behavior is clearly identified.
- No unapproved external services have been introduced.

---

# 56. AUTONOMOUS EXECUTION DIRECTIVE

Begin immediately.

Read the original Master Prompt, Audio Quality Overhaul V2, Token Optimization Protocol, AGENTS.md, and relevant project documentation.

Inspect the existing implementation.

Replace the canceled Cloudflare R2 architecture.

Preserve reusable content management components.

Implement Google Play Asset Delivery.

Implement Apple-hosted Background Assets.

Implement the shared content delivery abstraction.

Implement the automated asset pack production pipeline.

Implement local content resolution.

Implement offline playback integration.

Implement dependency management.

Implement subscription entitlement integration.

Implement platform-specific fallback behavior.

Implement polished Download Manager interfaces.

Implement storage management.

Implement automated validation.

Preserve all approved audio quality requirements.

Preserve Sonvella's premium visual identity, animations, gestures, and smooth interactions.

Do not introduce a proprietary backend.

Do not introduce usage-based external hosting.

Do not sacrifice audio quality to reduce asset size.

Do not sacrifice product quality to simplify native integration.

Do not silently remove approved features.

If developer account access, signing identities, physical devices, or store configuration are unavailable:

- Implement all independent functionality.
- Build local development providers.
- Generate test fixtures.
- Generate platform packaging artifacts.
- Run all available automated tests.
- Prepare exact owner-facing setup instructions.
- Record unresolved blockers.
- Continue independent development.

Request owner intervention only when genuinely required.

Do not claim successful store deployment without verification.

Do not claim production-ready native asset delivery based solely on simulated tests.

Do not merely produce an architectural proposal.

Implement, test, profile, document, and integrate the complete system.

**SONVELLA — Sound becomes a world.**

**Premium audio. Immersive experiences. Offline-first playback. Store-hosted content. Predictable infrastructure costs.**
