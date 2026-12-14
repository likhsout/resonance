# Resonance v1.1.1

## New
- **Press-and-Hold Track Menu & Delete from Device**: Long-press any track in Library/Search to open its options sheet, including a new **Delete from Device** option using Android's Scoped Storage confirmation dialog (zero write permissions).
- **Playlists & Folders in Library**: Added **Playlists** and **Folders** directly to the Library segment bar for instant access.

## Changed
- **Smoother Now Playing Swipe**: Artwork palette extraction now runs on a downscaled 48×48 image after a 260ms settle debounce, preventing frame drops mid-swipe.
- **Full-Bleed Cover Glow**: Removed the horizontal clip boundary around the Now Playing carousel so album art glows fade smoothly on all four sides with no hard border.

## Fixed
- **Hive Startup Safety**: Slow startups no longer risk deleting playlists, favorites, or saved positions (`TimeoutException` waits instead of wiping boxes).
- **Special Characters in Filenames**: Tracks with `#`, `?`, or `%` in their file paths now encode via `Uri.file(...)` and play normally.
- **Playback Reliability**: Serialized track loads with a generation token to prevent crossed loads on rapid skips, and surfaced errors cleanly when a broken last track fails with repeat off.
- **Library & Permissions**: Fixed `"Only selected"` folder mode starting state, kept the Library **Favorites** chip synced in real time, separated scan errors from permission denials, and routed permanently denied storage permissions to Android App Settings.
- **Player UI & Accessibility**: Fixed Back button exit after collapsing the player, synced dynamic artwork colors on carousel swipe & vinyl view, fixed seek bar last-second handle freeze, fixed `MarqueeText` large-font overflow & duplicate loops, and added screen-reader labels.

## Notes
- **100% Offline**: Zero `INTERNET` permissions, zero analytics or telemetry.
- **Artifact**: ARM64-v8a release APK (`app-arm64-v8a-release.apk`), minified with R8/ProGuard.
