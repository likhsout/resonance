import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../../core/theme/app_theme.dart';

/// Material 3 Expressive Vinyl Turntable widget with continuous spinning physics,
/// grooved record aesthetics, stylized tonearm, and gesture interaction.
class VinylTurntableWidget extends StatefulWidget {
  final int trackId;
  final int? albumId;
  final bool isPlaying;
  final double size;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onSkipNext;
  final VoidCallback onSkipPrevious;
  final VoidCallback onOpenQueue;
  final VoidCallback onDoubleTapFavorite;
  final ValueChanged<Uint8List?>? onArtworkLoaded;

  const VinylTurntableWidget({
    super.key,
    required this.trackId,
    this.albumId,
    required this.isPlaying,
    this.size = 280,
    required this.onTogglePlayPause,
    required this.onSkipNext,
    required this.onSkipPrevious,
    required this.onOpenQueue,
    required this.onDoubleTapFavorite,
    this.onArtworkLoaded,
  });

  @override
  State<VinylTurntableWidget> createState() => _VinylTurntableWidgetState();
}

class _VinylTurntableWidgetState extends State<VinylTurntableWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotationController;
  bool _showHeartBurst = false;
  int _artGen = 0;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );

    if (widget.isPlaying) {
      _rotationController.repeat();
    }
    _notifyArtwork();
  }

  Future<void> _notifyArtwork() async {
    final cb = widget.onArtworkLoaded;
    if (cb == null) return;
    final gen = ++_artGen;
    try {
      final audioQuery = OnAudioQuery();
      var bytes = await audioQuery.queryArtwork(
        widget.trackId,
        ArtworkType.AUDIO,
        format: ArtworkFormat.JPEG,
        size: 400,
        quality: 80,
      );
      if ((bytes == null || bytes.isEmpty) &&
          widget.albumId != null &&
          widget.albumId! > 0) {
        bytes = await audioQuery.queryArtwork(
          widget.albumId!,
          ArtworkType.ALBUM,
          format: ArtworkFormat.JPEG,
          size: 400,
          quality: 80,
        );
      }
      if (mounted && gen == _artGen) {
        widget.onArtworkLoaded?.call(bytes);
      }
    } catch (_) {
      if (mounted && gen == _artGen) {
        widget.onArtworkLoaded?.call(null);
      }
    }
  }

  @override
  void didUpdateWidget(VinylTurntableWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _rotationController.repeat();
      } else {
        _rotationController.stop(canceled: false);
      }
    }
    if (widget.trackId != oldWidget.trackId) {
      _notifyArtwork();
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  void _triggerDoubleTap() {
    widget.onDoubleTapFavorite();
    setState(() => _showHeartBurst = true);
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _showHeartBurst = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final size = widget.size;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTogglePlayPause,
      onDoubleTap: _triggerDoubleTap,
      onHorizontalDragEnd: (details) {
        final vx = details.velocity.pixelsPerSecond.dx;
        if (vx < -200) {
          widget.onSkipNext();
        } else if (vx > 200) {
          widget.onSkipPrevious();
        }
      },
      onVerticalDragEnd: (details) {
        final vy = details.velocity.pixelsPerSecond.dy;
        if (vy < -200) {
          widget.onOpenQueue();
        }
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ambient soft glow behind vinyl
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            width: size * 0.92,
            height: size * 0.92,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: widget.isPlaying
                      ? colorScheme.primary.withValues(alpha: 0.35)
                      : Colors.black.withValues(alpha: 0.25),
                  blurRadius: widget.isPlaying ? 36 : 16,
                  spreadRadius: widget.isPlaying ? 6 : 2,
                ),
              ],
            ),
          ),

          // Spinning Vinyl Disc
          RotationTransition(
            turns: _rotationController,
            child: SizedBox(
              width: size,
              height: size,
              child: CustomPaint(
                painter: _VinylRecordPainter(
                  grooveColor: Colors.white.withValues(alpha: 0.08),
                  baseColor: const Color(0xFF141316),
                ),
                child: Center(
                  // Inner Vinyl Label & Album Art
                  child: Container(
                    width: size * 0.44,
                    height: size * 0.44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFFC93C), // Retro vinyl warm yellow
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(6),
                    child: ClipOval(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          QueryArtworkWidget(
                            id: widget.trackId,
                            type: ArtworkType.AUDIO,
                            size: 800,
                            quality: 100,
                            keepOldArtwork: true,
                            nullArtworkWidget: Container(
                              color: const Color(0xFFFFC93C),
                              child: const Center(
                                child: Icon(
                                  Icons.music_note_rounded,
                                  color: Color(0xFF1A1A1A),
                                  size: 32,
                                ),
                              ),
                            ),
                          ),
                          // Center Spindle Hole
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colorScheme.surface,
                              border: Border.all(
                                color: const Color(0xFF141316),
                                width: 2.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Stylized Tonearm (needle arm in top-right corner)
          Positioned(
            top: 2,
            right: 8,
            child: AnimatedRotation(
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              turns: widget.isPlaying ? 0.06 : 0.0,
              alignment: Alignment.topRight,
              child: CustomPaint(
                size: const Size(64, 110),
                painter: _TonearmPainter(accentColor: colorScheme.primary),
              ),
            ),
          ),

          // Double tap heart burst overlay
          if (_showHeartBurst)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.5, end: 1.4),
              duration: const Duration(milliseconds: 500),
              curve: Curves.elasticOut,
              builder: (context, scale, child) {
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppSemanticColors.of(context).scrim,
                    ),
                    child: Icon(
                      Icons.favorite_rounded,
                      color: AppSemanticColors.of(context).favorite,
                      size: 64,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Custom painter for authentic vinyl disc grooves and metallic reflection
class _VinylRecordPainter extends CustomPainter {
  final Color grooveColor;
  final Color baseColor;

  _VinylRecordPainter({required this.grooveColor, required this.baseColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Disc base
    final basePaint = Paint()
      ..color = baseColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, basePaint);

    // Grooves
    final groovePaint = Paint()
      ..color = grooveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final grooveRadii = [
      radius * 0.94,
      radius * 0.90,
      radius * 0.86,
      radius * 0.81,
      radius * 0.77,
      radius * 0.72,
      radius * 0.67,
      radius * 0.62,
      radius * 0.56,
      radius * 0.50,
    ];

    for (final r in grooveRadii) {
      canvas.drawCircle(center, r, groovePaint);
    }

    // Outer rim highlight
    final rimPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, radius - 1, rimPaint);

    // Subtle sheen / reflection overlay
    final sheenPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.08),
          Colors.transparent,
          Colors.white.withValues(alpha: 0.04),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, sheenPaint);
  }

  @override
  bool shouldRepaint(covariant _VinylRecordPainter oldDelegate) => false;
}

/// Custom painter for stylized modern tonearm needle
class _TonearmPainter extends CustomPainter {
  final Color accentColor;

  _TonearmPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final pivot = Offset(size.width - 12, 12);

    // Pivot base
    final pivotPaint = Paint()
      ..color = const Color(0xFF424242)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pivot, 10, pivotPaint);

    final pivotAccent = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pivot, 4, pivotAccent);

    // Metal Arm
    final armPaint = Paint()
      ..color = const Color(0xFFC0C0C0)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(pivot.dx, pivot.dy)
      ..lineTo(size.width - 20, size.height * 0.6)
      ..lineTo(14, size.height - 12);
    canvas.drawPath(path, armPaint);

    // Cartridge / headshell at end
    final headPaint = Paint()
      ..color = const Color(0xFF212121)
      ..style = PaintingStyle.fill;
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(12, size.height - 10),
        width: 14,
        height: 20,
      ),
      const Radius.circular(3),
    );
    canvas.save();
    canvas.translate(12, size.height - 10);
    canvas.rotate(-math.pi / 5);
    canvas.translate(-12, -(size.height - 10));
    canvas.drawRRect(headRect, headPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TonearmPainter oldDelegate) => false;
}
