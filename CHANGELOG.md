# Changelog

All notable changes to **Resonance** are documented in this file.

## [1.1.3+5] - 2026-12-15

### Added
- **Multi-Select Songs for Playlists**: Added a **Select multiple songs** mode (`checklist` icon) in the Library Songs view with select-all / clear-all controls and a batch **Add to Playlist** sheet (including creating a new playlist directly from the selected tracks).
- **Batch Add Inside Playlists**: Added an **Add songs** button inside custom playlist detail sheets with a searchable multi-select picker.

## [1.1.2+4] - 2026-12-15

### Added
- **Permanent Release Signing**: Configured `android/app/build.gradle.kts` to sign release builds with a dedicated 2048-bit RSA release keystore (`resonance-release.jks`), enabling seamless in-place upgrades going forward.

### Fixed
- **Queue & Shuffle Edge Cases**:
  - Removing the currently playing track from the queue now loads the replacement track cleanly instead of skipping the next one.
  - Shuffle with Repeat Off now stops cleanly once every track has played instead of looping indefinitely.
  - **Play Next** items now play immediately next even when Shuffle is enabled.
  - Natural track completion no longer re-saves the cleared playback position.
- **Polish**: Capped Sleep Timer `+5`/`+15 min` extensions at 240 minutes, fixed `"1 tracks"` / `"1 results found"` plurals, and guarded the New Playlist **Create** button against double-tap duplicates.

## [1.1.1+3] - 2026-12-14

### Added
- **Press-and-Hold Track Options & Delete from Device**: Long-pressing any track opens the options sheet with a new **Delete from Device** action powered by Android 11+ Scoped Storage (`MediaStore.createDeleteRequest`), requiring zero write permissions.
- **Reachable Playlists & Folders**: Added **Playlists** and **Folders** directly to the Library segment bar.

### Changed
- **Debounced 48×48 Palette Extraction**: Downscaled cover color quantization to 48×48 and debounced by 260ms so swiping the Now Playing carousel stays smooth at full refresh rate.
- **Full-Bleed Now Playing Cover Glow**: Moved horizontal padding inside each carousel page so the cover glow fades out cleanly with zero left/right clip edges.

### Fixed
- **Data Safety**: `_openBoxSafely` no longer deletes Hive boxes on startup `TimeoutException` — only on genuine corruption.
- **Special-Character Filenames**: Encoded local track URIs with `Uri.file(...)` so paths containing `#`, `?`, or `%` play cleanly.
- **Playback State & Races**: Added `_loadGeneration` to drop stale loads on rapid taps and prevented broken last tracks from staying stuck on `loading`.
- **Library & Permissions**: Fixed `FolderFilterMode.onlySelected` initial state, wired Library **Favorites** chip reactively, distinguished scan errors from permission denials, cleared hidden search on segment switches, and opened Android App Settings on permanently denied storage permission.
- **Player UI & Accessibility**: Fixed Back button exit after collapsing the player, synced dynamic theme/backdrop on carousel swipe & vinyl view, fixed `FluidSeekBar` last-second freeze + `Semantics`, fixed `MarqueeText` large font scaling + duplicate loops, and added accessibility tooltips on `TrackTile`.

## [1.1.0+2] - 2026-12-14

### Added
- **Material 3 Expressive Redesign**: Unified design system (`lib/core/theme/`) with `Outfit` variable font, tabular figures, dynamic wallpaper + album-art theming, tonal surface ladders, `FloatingNavDock`, `ExpressiveSheet`, `ExpressiveGroupedList`, `ExpressivePressable`, and `ExpressiveEntrance` staggered animations.
- **Now Playing `PageView` Artwork Carousel**: 1:1 horizontal swipe physics with pre-decoded neighbor covers (`allowImplicitScrolling`), ambient glow without clipped borders, and `FluidSeekBar`.
- **Custom Playback Speed (`0.25x – 4.00x`)**: Added `±0.05x` fine steppers, inline numeric custom input, and quick access from Audio Settings.
- **Custom Sleep Timer (`1–240 min`)**: Added expandable custom timer with slider, `±5 min` steppers, numeric input, and live `+5 min` / `+15 min` extension chips.
- **Live "Stats for Nerds" Overlay**: Added an on/off toggle in Now Playing **Track Options** displaying live codec, lossless/lossy badge, estimated bitrate, file size, playback speed, time, and queue position.
- **Remember Playback Position Threshold**: Added `Only remember long tracks` (`Any length`, `> 5 min`, `> 10 min`, `> 15 min`, `> 30 min`) in Audio & Playback settings.
- **About Page Developer & Source Info**: Renamed `About & Privacy` to `About` and added `@likhsout` GitHub profile and `github.com/likhsout/resonance` repository info with offline-safe copy-to-clipboard.
- **Android Media Session & Release Hardening**: Added `MediaSessionService`, monochrome notification icon, R8/ProGuard rules, and `res/raw/keep.xml`.

### Changed
- Flattened button styling (`BouncyControlPill`, `ExpressivePlayPauseButton`, Home scallop/cover buttons) to authentic Material 3 Expressive tonal surfaces.
- Miniplayer swipe transitions use sequential non-overlapping fade-through with clipped drag bounds.
- Swiping Resonance out of Recent apps stops playback, clears the media notification, and stops `AudioService` (`android:stopWithTask="true"` + `onTaskRemoved()`).

### Fixed
- Eliminated frame-0 miniplayer expansion jitter by pre-mounting `NowPlayingPage` offstage with `TickerMode`.
- Fixed native `ui.Image` decode leaks in `AdaptiveArtworkCard` by reading encoded image header dimensions only.
- Fixed clipped rectangular border around Now Playing album art caused by `PageView` bounds clipping the ambient glow.
- Fixed dark-mode semantic color contrast (WCAG AA) and light-mode status bar icon contrast over Now Playing.

## [1.0.0+1] - Initial Release
- 100% offline local music player built with Flutter, BLoC, Hive, and Clean Architecture.
