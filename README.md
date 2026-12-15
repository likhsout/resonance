# Resonance

**Resonance** is a 100% offline, Material 3 Expressive local music player for Android built with Flutter.

- **Latest Release:** [v1.1.3](https://github.com/likhsout/resonance/releases/tag/v1.1.3) (`app-arm64-v8a-release.apk`)
- **Privacy Guarantee:** Zero `INTERNET` permission, zero analytics, zero telemetry.

---

## Features

### Material 3 Expressive Design
- **Dynamic & Tonal Theming:** Adapts to your system wallpaper and active album artwork (`dynamic_color` + `palette_generator`), with Light, Dark, and true AMOLED Black modes plus curated accent presets.
- **Typography & Surfaces:** Bundled `Outfit` variable-weight font with tabular figures, tonal surface ladders, `FloatingNavDock`, `ExpressiveSheet`, `ExpressiveGroupedList`, and staggered entrance animations.
- **Fluid Motion:** Spring-driven press physics, smooth sheet curves, fade-through track transitions, and animated active-row highlights.

### Now Playing & Controls
- **1:1 Artwork Carousel:** Smooth `PageView` swipe navigation between queued tracks with pre-decoded neighbor covers, adaptive aspect-ratio framing, and an optional **Vinyl Turntable** view.
- **FluidSeekBar & Gestures:** Responsive seek bar, double-tap cover to favorite, swipe up for Queue, and swipe down to collapse.
- **Custom Playback Speed (`0.25x – 4.00x`):** Presets, `±0.05x` fine steppers, and direct numeric input.
- **Custom Sleep Timer (`1–240 min`):** Presets, **End of Track**, custom slider/steppers/numeric entry, and `+5 min` / `+15 min` extensions while active.
- **Live Stats for Nerds:** Toggleable in-player overlay (from **⋮ Track Options**) showing codec, lossless/lossy status, estimated bitrate, file size, speed, time, and queue position, plus a full technical specs sheet.
- **Lyrics & A–B Loop:** Auto-scrolling `.lrc` synced lyrics reader with tap-to-seek and A–B section looping.

### Smart Resume & Library
- **Smart Playback Resume:** Automatically saves playback position on pause, track skip, backgrounding, and periodic checkpoints. Includes a configurable **Only remember long tracks** threshold (`Any length`, `> 5 min`, `> 10 min`, `> 15 min`, `> 30 min`) in **Audio & Playback**.
- **Library & Organization:** Songs, Albums, Artists, Folders (with include/exclude rules), Playlists, Favorites, Fast Scroller, and instant Search.
- **Android Media Session:** Lockscreen, notification, and headset controls via `audio_service`. Pressing Home or locking the screen keeps music playing; swiping Resonance from Recent apps stops playback and clears the notification.

---

## Privacy by Design

Resonance is strictly isolated offline:
- **No `android.permission.INTERNET`** in `AndroidManifest.xml`.
- **No network SDKs, analytics, crash reporters, or trackers.**
- **Read-only media access** (`READ_MEDIA_AUDIO` on Android 13+, `READ_EXTERNAL_STORAGE` on older versions).

---

## Architecture & Tech Stack

- **Clean Architecture:** Strict 3-layer separation (`presentation` → `domain` → `data`) with pure-Dart domain models and contracts.
- **State & DI:** `flutter_bloc` + `equatable`, `get_it` service locator (`lib/core/injection.dart`).
- **Storage & Media:** `hive` local key-value storage, `on_audio_query` metadata scanning, `simple_audio_kit` playback engine, `audio_service` media session.
- **Design Tokens:** Centralized in `lib/core/theme/` (`app_colors.dart`, `app_shapes.dart`, `app_typography.dart`, `app_motion.dart`, `app_theme.dart`).

---

## Development & Build

```bash
# Static analysis
flutter analyze --no-pub

# Run unit and widget tests
flutter test --no-pub

# Build ARM64 release APK
flutter build apk --release --target-platform android-arm64 --split-per-abi --no-pub
```

---

## Links

- [CHANGELOG.md](CHANGELOG.md)
- [RELEASE_NOTES.md](RELEASE_NOTES.md)
- [GitHub Releases](https://github.com/likhsout/resonance/releases)
- Author: [@likhsout](https://github.com/likhsout)
