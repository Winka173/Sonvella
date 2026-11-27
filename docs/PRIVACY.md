# Data in the Rain Observatory development build

Sonvella plays bundled audio without a user account. The listening interface includes no analytics, ads, microphone access, personal media uploads or cloud synchronization. The web version requests application files from its serving origin. The supplied local preview binds to the loopback interface on this computer. A hosted deployment may have its own server logs, which require separate publication disclosure.

| Data | Purpose | Location and control |
|---|---|---|
| Language, mixer levels, favorite, recent listening flag and named mixes | Restore listening and navigation preferences | Local preferences on native platforms and origin storage in the browser. Clear recent playback in Library. Delete individual mixes from Library. |
| Focus activity, start time, elapsed work and distraction count | Resume a timer and show recent focus activity | Local preferences. Clear focus history in Rituals. Ending a focus session writes a new recent record. |
| Starter cache | Reload playback without a network connection | Browser Cache Storage at the app origin. Clear site data to remove it. Storage quotas or the browser may evict it. |
| Mix code | Let listeners exchange layer levels explicitly | Version, scene ID and the three layer gains. Copying it writes to the clipboard. Pasting a code validates and applies those settings on the device. |

OS or browser data controls can clear app/site data. Android disables automatic application backup in the source manifest. On store-enabled builds, Google Play or Apple handles pack delivery and the store purchase flow. Sonvella verifies access on-device. Review the merged manifest and actual store SDK behavior before completing Data safety. Both languages of the [public Privacy Policy](PRIVACY_POLICY.md) and [Terms of Service](TERMS_OF_SERVICE.md) are accessible offline from About Sonvella. Any future hosting logs, journals or owner-managed backups require a separate disclosure review.
