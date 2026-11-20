import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:flutter/widgets.dart';

/// `waveform()` of the design generator: 29 symmetric bars that fade into dots at both ends,
/// [width] wide, centred in a box of [width] x [height]. When [live] the bars move (unless
/// the platform asks to reduce motion, then they hold the frame's still); otherwise every bar
/// is 6 px (a flat line, 17 Connecting).
class Waveform extends StatefulWidget {
  const Waveform({super.key, this.live = true, this.width = 300, this.color = AppColors.blue});

  final bool live;
  final double width;
  final Color color;

  /// Tallest bar (8 + 54) plus room.
  static const double height = 64;

  @override
  State<Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<Waveform> with SingleTickerProviderStateMixin {
  late final AnimationController _phase = AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Waveform oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final animate = widget.live && !MediaQuery.disableAnimationsOf(context);
    if (animate && !_phase.isAnimating) {
      unawaited(_phase.repeat());
    } else if (!animate && _phase.isAnimating) {
      _phase
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.width,
          height: Waveform.height,
          child: CustomPaint(
            painter: _WaveformPainter(live: widget.live, color: widget.color, phase: _phase),
          ),
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({required this.live, required this.color, required this.phase}) : super(repaint: phase);

  final bool live;
  final Color color;
  final Animation<double> phase;

  static const _n = 29;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final gap = size.width / (_n - 1);
    const mid = (_n - 1) / 2;
    final shift = phase.value * 2 * math.pi;
    for (var i = 0; i < _n; i++) {
      final x = i * gap;
      final t = (i - mid).abs() / mid;
      if (t > 0.72) {
        final alpha = ((0.55 - (t - 0.72)) * 100).round() / 100;
        canvas.drawCircle(Offset(x, cy), 2, Paint()..color = color.withValues(alpha: alpha));
        continue;
      }
      final h = live ? math.max(6.0, 8 + 54 * math.pow(1 - t, 1.6) * math.sin(i * 1.7 + 0.4 + shift).abs()) : 6.0;
      final alpha = ((0.95 - t * 0.5) * 100).round() / 100;
      final bar = RRect.fromRectAndRadius(Rect.fromLTWH(x - 1.75, cy - h / 2, 3.5, h), const Radius.circular(1.75));
      canvas.drawRRect(bar, Paint()..color = color.withValues(alpha: alpha));
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) => old.live != live || old.color != color || old.phase != phase;
}
