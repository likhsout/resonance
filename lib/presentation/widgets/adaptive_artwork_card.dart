import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../../core/theme/app_theme.dart';

/// An adaptive artwork card that detects the natural aspect ratio of the artwork
/// (seamlessly handling 16:9, 1:1, or arbitrary ratios) without cropping.
/// Includes spring-based scale reactions to play/pause state and glowing ambient shadows.
class AdaptiveArtworkCard extends StatefulWidget {
  final int trackId;
  final int? albumId;
  final bool isPlaying;
  final Color glowColor;
  final double maxWidth;
  final double maxHeight;
  final Uint8List? initialBytes;
  final VoidCallback? onTogglePlayPause;
  final ValueChanged<Uint8List?>? onArtworkLoaded;

  /// Draws the coloured glow around the cover. Off for covers that are not
  /// the current one (e.g. neighbours in a carousel).
  final bool showGlow;

  const AdaptiveArtworkCard({
    super.key,
    required this.trackId,
    this.albumId,
    required this.isPlaying,
    required this.glowColor,
    required this.maxWidth,
    required this.maxHeight,
    this.initialBytes,
    this.onTogglePlayPause,
    this.onArtworkLoaded,
    this.showGlow = true,
  });

  @override
  State<AdaptiveArtworkCard> createState() => _AdaptiveArtworkCardState();
}

class _AdaptiveArtworkCardState extends State<AdaptiveArtworkCard> {
  static const int _maxCacheSize = 20;
  static final LinkedHashMap<int, Uint8List?> _artworkCache =
      LinkedHashMap<int, Uint8List?>();
  static final LinkedHashMap<int, double> _ratioCache =
      LinkedHashMap<int, double>();

  static void _putCache(int id, Uint8List? bytes, double ratio) {
    if (_artworkCache.length >= _maxCacheSize) {
      final oldest = _artworkCache.keys.first;
      _artworkCache.remove(oldest);
      _ratioCache.remove(oldest);
    }
    _artworkCache[id] = bytes;
    _ratioCache[id] = ratio;
  }

  Uint8List? _bytes;
  double _aspectRatio = 1.0;
  bool _isLoading = true;
  bool _showFeedback = false;
  int _loadGen = 0;

  void _triggerTapFeedback() {
    if (widget.onTogglePlayPause == null) return;
    setState(() => _showFeedback = true);
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) {
        setState(() => _showFeedback = false);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _loadArtwork();
  }

  @override
  void didUpdateWidget(covariant AdaptiveArtworkCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trackId != widget.trackId ||
        oldWidget.initialBytes != widget.initialBytes) {
      _loadArtwork();
    } else if (oldWidget.onArtworkLoaded == null &&
        widget.onArtworkLoaded != null &&
        !_isLoading) {
      // Pre-built carousel neighbour just became the active page: report its
      // already-loaded bytes so DynamicThemeCubit updates the backdrop/theme.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onArtworkLoaded?.call(_bytes);
      });
    }
  }

  Future<double> _readAspectRatio(Uint8List bytes) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    try {
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final w = descriptor.width;
      final h = descriptor.height;
      if (h > 0) {
        return (w / h).clamp(0.5, 2.4);
      }
    } catch (_) {
      return 1.0;
    } finally {
      descriptor?.dispose();
      buffer?.dispose();
    }
    return 1.0;
  }

  Future<void> _loadArtwork() async {
    final trackId = widget.trackId;
    final gen = ++_loadGen;

    if (widget.initialBytes != null) {
      final bytes = widget.initialBytes!;
      final ratio = await _readAspectRatio(bytes);
      _putCache(trackId, bytes, ratio);
      if (mounted && gen == _loadGen) {
        setState(() {
          _bytes = bytes;
          _aspectRatio = ratio;
          _isLoading = false;
        });
        widget.onArtworkLoaded?.call(bytes);
      }
      return;
    }

    if (_artworkCache.containsKey(trackId)) {
      // LRU refresh: move to end of map
      final cachedBytes = _artworkCache.remove(trackId);
      final cachedRatio = _ratioCache.remove(trackId) ?? 1.0;
      _artworkCache[trackId] = cachedBytes;
      _ratioCache[trackId] = cachedRatio;

      if (mounted && gen == _loadGen) {
        setState(() {
          _bytes = cachedBytes;
          _aspectRatio = cachedRatio;
          _isLoading = false;
        });
        widget.onArtworkLoaded?.call(cachedBytes);
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final audioQuery = OnAudioQuery();
      // Balanced high quality query (800px, 85% quality to prevent OOM)
      var bytes = await audioQuery.queryArtwork(
        trackId,
        ArtworkType.AUDIO,
        format: ArtworkFormat.JPEG,
        size: 800,
        quality: 85,
      );

      // Fallback to album artwork if audio query had no embedded track art
      if ((bytes == null || bytes.isEmpty) &&
          widget.albumId != null &&
          widget.albumId! > 0) {
        bytes = await audioQuery.queryArtwork(
          widget.albumId!,
          ArtworkType.ALBUM,
          format: ArtworkFormat.JPEG,
          size: 800,
          quality: 85,
        );
      }

      double ratio = 1.0;
      if (bytes != null && bytes.isNotEmpty) {
        ratio = await _readAspectRatio(bytes);
      }

      _putCache(trackId, bytes, ratio);

      if (mounted && gen == _loadGen) {
        setState(() {
          _bytes = bytes;
          _aspectRatio = ratio;
          _isLoading = false;
        });
        widget.onArtworkLoaded?.call(bytes);
      }
    } catch (_) {
      if (mounted && gen == _loadGen) {
        setState(() {
          _bytes = null;
          _aspectRatio = 1.0;
          _isLoading = false;
        });
        widget.onArtworkLoaded?.call(null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Calculate proportional width and height preserving natural aspect ratio
    double targetWidth;
    double targetHeight;

    if (_aspectRatio >= 1.0) {
      // Landscape (16:9) or Square (1:1)
      targetWidth = widget.maxWidth;
      targetHeight = targetWidth / _aspectRatio;
      if (targetHeight > widget.maxHeight) {
        targetHeight = widget.maxHeight;
        targetWidth = targetHeight * _aspectRatio;
      }
    } else {
      // Portrait
      targetHeight = widget.maxHeight;
      targetWidth = targetHeight * _aspectRatio;
      if (targetWidth > widget.maxWidth) {
        targetWidth = widget.maxWidth;
        targetHeight = targetWidth / _aspectRatio;
      }
    }

    final isWidescreen = _aspectRatio >= 1.4; // 16:9 or similar
    final borderRadius = BorderRadius.circular(isWidescreen ? 24 : 28);
    final semantic = Theme.of(context).extension<AppSemanticColors>();
    final scrimColor = semantic?.scrim ?? colorScheme.scrim;

    return Center(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          widget.onTogglePlayPause?.call();
          _triggerTapFeedback();
        },
        child: AnimatedScale(
          scale: widget.isPlaying ? 1.0 : 0.94,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutBack,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                width: targetWidth,
                height: targetHeight,
                decoration: BoxDecoration(
                  borderRadius: borderRadius,
                  // Two layers: a wide glow in the cover's own colour that
                  // lights the space around it, and a tight dark contact
                  // shadow that lifts it off the page.
                  boxShadow: [
                    BoxShadow(
                      color: widget.glowColor.withValues(
                        alpha: !widget.showGlow
                            ? 0.0
                            : (widget.isPlaying ? 0.32 : 0.18),
                      ),
                      blurRadius: widget.isPlaying ? 28 : 18,
                      spreadRadius: -2,
                      offset: Offset(0, widget.isPlaying ? 12 : 7),
                    ),
                    BoxShadow(
                      color: const Color(0xFF000000).withValues(
                        alpha: !widget.showGlow
                            ? 0.0
                            : (widget.isPlaying ? 0.16 : 0.10),
                      ),
                      blurRadius: widget.isPlaying ? 14 : 8,
                      spreadRadius: -2,
                      offset: Offset(0, widget.isPlaying ? 6 : 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: borderRadius,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _buildArtworkContent(
                      context,
                      colorScheme,
                      targetWidth,
                      targetHeight,
                    ),
                  ),
                ),
              ),
              // Transient feedback ripple overlay
              IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _showFeedback ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scrimColor,
                    ),
                    child: Icon(
                      widget.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 40,
                      color: colorScheme.onInverseSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildArtworkContent(
    BuildContext context,
    ColorScheme colorScheme,
    double width,
    double height,
  ) {
    if (_isLoading) {
      return Container(
        key: const ValueKey('loading'),
        width: width,
        height: height,
        color: colorScheme.surfaceContainerHighest,
        child: const Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    if (_bytes == null || _bytes!.isEmpty) {
      return Container(
        key: const ValueKey('placeholder'),
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.primaryContainer,
              colorScheme.surfaceContainerHighest,
            ],
          ),
        ),
        child: Icon(
          Icons.music_note_rounded,
          size: (height * 0.4).clamp(48.0, 96.0),
          color: colorScheme.primary,
        ),
      );
    }

    return SizedBox(
      key: ValueKey('art_${widget.trackId}'),
      width: width,
      height: height,
      child: Image.memory(
        _bytes!,
        width: width,
        height: height,
        fit: BoxFit.contain, // Never crops 16:9 or 1:1!
        filterQuality: FilterQuality.high,
      ),
    );
  }
}
