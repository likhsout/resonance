import 'package:flutter/material.dart';

/// Smooth auto-scrolling marquee text widget for long song titles and artist names.
/// Only animates when the text overflows the available width, preserving battery and CPU.
class MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration pauseDuration;
  final double pixelsPerSecond;
  final double fadeWidth;
  final TextAlign textAlign;

  const MarqueeText({
    super.key,
    required this.text,
    this.style,
    this.pauseDuration = const Duration(milliseconds: 1600),
    this.pixelsPerSecond = 32.0,
    this.fadeWidth = 14.0,
    this.textAlign = TextAlign.start,
  });

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText> {
  late final ScrollController _scrollController = ScrollController();
  bool _isScrolling = false;
  double _maxScrollExtent = 0.0;
  int _loopToken = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndStartScroll());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _checkAndStartScroll(),
      );
    } else {
      _stopScroll();
    }
  }

  @override
  void didUpdateWidget(covariant MarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _stopScroll();
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _checkAndStartScroll(),
      );
    }
  }

  @override
  void dispose() {
    _stopScroll();
    _scrollController.dispose();
    super.dispose();
  }

  void _stopScroll() {
    _loopToken++;
    _isScrolling = false;
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _checkAndStartScroll() async {
    if (!mounted ||
        !_scrollController.hasClients ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }

    _maxScrollExtent = _scrollController.position.maxScrollExtent;
    if (_maxScrollExtent > 4.0 && !_isScrolling) {
      _isScrolling = true;
      final token = ++_loopToken;
      _runMarqueeLoop(token);
    }
  }

  Future<void> _runMarqueeLoop(int token) async {
    while (mounted &&
        _isScrolling &&
        token == _loopToken &&
        _scrollController.hasClients) {
      await Future.delayed(widget.pauseDuration);
      if (!mounted ||
          !_isScrolling ||
          token != _loopToken ||
          !_scrollController.hasClients) {
        break;
      }

      final durationMs = ((_maxScrollExtent / widget.pixelsPerSecond) * 1000)
          .round();
      await _scrollController.animateTo(
        _maxScrollExtent,
        duration: Duration(milliseconds: durationMs),
        curve: Curves.linear,
      );

      if (!mounted ||
          !_isScrolling ||
          token != _loopToken ||
          !_scrollController.hasClients) {
        break;
      }
      await Future.delayed(widget.pauseDuration);

      if (!mounted ||
          !_isScrolling ||
          token != _loopToken ||
          !_scrollController.hasClients) {
        break;
      }
      await _scrollController.animateTo(
        0,
        duration: Duration(milliseconds: durationMs),
        curve: Curves.linear,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Measure plain text width respecting system text scale factor
        final textPainter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          maxLines: 1,
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
        )..layout();

        final overflows = textPainter.width > constraints.maxWidth;

        if (!overflows) {
          return Text(
            widget.text,
            maxLines: 1,
            style: widget.style,
            textAlign: widget.textAlign,
            overflow: TextOverflow.clip,
          );
        }

        Widget scrollable = SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Text(
            widget.text,
            maxLines: 1,
            style: widget.style,
            softWrap: false,
          ),
        );

        if (widget.fadeWidth > 0) {
          final child = scrollable;
          // Each edge fades only where text is actually hidden past it, so
          // the first letter is never faded while the title is at rest.
          scrollable = AnimatedBuilder(
            animation: _scrollController,
            builder: (context, _) {
              var offset = 0.0;
              var max = textPainter.width - constraints.maxWidth;
              if (_scrollController.hasClients &&
                  _scrollController.position.hasContentDimensions) {
                offset = _scrollController.offset;
                max = _scrollController.position.maxScrollExtent;
              }
              final fade = widget.fadeWidth;
              final left = (offset / fade).clamp(0.0, 1.0);
              final right = ((max - offset) / fade).clamp(0.0, 1.0);
              return ShaderMask(
                shaderCallback: (rect) {
                  final edge = (fade / rect.width).clamp(0.01, 0.15);
                  return LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 1 - left),
                      Colors.black,
                      Colors.black,
                      Colors.black.withValues(alpha: 1 - right),
                    ],
                    stops: [0.0, edge, 1.0 - edge, 1.0],
                  ).createShader(rect);
                },
                blendMode: BlendMode.dstIn,
                child: child,
              );
            },
          );
        }

        return scrollable;
      },
    );
  }
}
