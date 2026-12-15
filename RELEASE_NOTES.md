# Resonance v1.1.2

## New
- **Permanent Release Signing**: Release APKs are now signed with a dedicated release keystore (`SHA-256: 600e008d179addad95bf5eb515d57e8474d7b392bca72980099de46c8d033007`) for seamless in-place upgrades on future releases.

## Fixed
- **Queue & Shuffle Edge Cases**:
  - Removing the currently playing track from the queue now plays the replacement track cleanly without skipping.
  - Shuffle with Repeat Off now stops cleanly after all tracks have played once.
  - **Play Next** now works reliably even when Shuffle is enabled.
  - Natural track completion no longer re-saves the cleared playback position.
- **UI Polish**: Capped Sleep Timer `+5` / `+15 min` extensions at 240 minutes, fixed singular/plural labels (`1 track`, `1 result found`), and prevented duplicate playlist creation on double-tap.

## Notes
- **One-Time Upgrade Note**: If upgrading from `v1.1.1` (debug-signed), uninstall `v1.1.1` once before installing `v1.1.2`. All future `v1.1.2+` releases will upgrade in-place.
- **100% Offline**: Zero `INTERNET` permissions, zero analytics or telemetry.
- **Artifact**: ARM64-v8a release APK (`app-arm64-v8a-release.apk`), minified with R8/ProGuard.
