# Resonance v1.1.0

## New
- **Material 3 Expressive UI**: Bundled `Outfit` variable typography with tabular figures, tonal surface cards, `FloatingNavDock`, `ExpressiveSheet`, `ExpressiveGroupedList`, and staggered entrance animations.
- **1:1 Now Playing Artwork Carousel**: Swipe smoothly between tracks in your queue with pre-decoded neighbor covers and `FluidSeekBar`.
- **Custom Playback Speed (`0.25x – 4.00x`)**: `±0.05x` fine steppers and custom numeric entry in the Playback Speed sheet.
- **Custom Sleep Timer (`1–240 min`)**: Slider, `±5 min` steppers, numeric input, and `+5 min` / `+15 min` extension chips while active.
- **Live Stats for Nerds Overlay**: Toggleable in-player overlay from Now Playing **⋮ Track Options** showing codec, bitrate, file size, speed, time, and queue position.
- **Long-Track Resume Threshold**: Choose to only remember playback position for tracks longer than `5`, `10`, `15`, or `30` minutes (or any length) in **Audio & Playback**.
- **About Page**: Renamed to **About** and added developer (`@likhsout`) and source repository (`github.com/likhsout/resonance`) links.

## Changed
- Flattened player transport and Home action buttons to clean Material 3 Expressive tonal surfaces.
- Swiping Resonance away from Recent apps now stops playback and clears the media notification while keeping Home/screen-off background playback active.
- Upgraded sheet open/close curves, heart spring pop, title/artist fade-through, and active-row color transitions.

## Fixed
- Fixed frame-0 miniplayer expansion jitter, miniplayer swipe title overlap, and clipped rectangular border around Now Playing album art.
- Fixed `AdaptiveArtworkCard` image header decoding to prevent native `ui.Image` leaks.
- Fixed dark-mode semantic contrast and light-mode status bar legibility on Now Playing.

## Notes
- **100% Offline**: Zero `INTERNET` permissions, zero analytics or telemetry.
- **Artifact**: ARM64-v8a release APK (`app-arm64-v8a-release.apk`), minified with R8/ProGuard.
