import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A deadline-driven progress ring and seconds label over the incoming caller portrait.
class IncomingCountdown extends ConsumerStatefulWidget {
  const IncomingCountdown({super.key, required this.deadline, required this.total});

  final DateTime deadline;
  final Duration total;

  @override
  ConsumerState<IncomingCountdown> createState() => _IncomingCountdownState();
}

class _IncomingCountdownState extends ConsumerState<IncomingCountdown> {
  Timer? _tick;
  int _lastAnnounced = -1;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final left = widget.deadline.difference(now);
    final leftMs = left.inMilliseconds;
    final seconds = leftMs <= 0 ? 0 : (leftMs / 1000).ceil();
    final totalMs = widget.total.inMilliseconds;
    final fraction = totalMs <= 0 ? 0.0 : (leftMs / totalMs).clamp(0.0, 1.0).toDouble();
    final urgent = seconds <= 5;
    final announce = seconds != _lastAnnounced && (seconds % 10 == 0 || urgent);
    if (announce) _lastAnnounced = seconds;
    final spoken = l.incomingSecondsLeft(seconds);

    return RepaintBoundary(
      child: SizedBox.expand(
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _CountdownRingPainter(fraction: fraction, urgent: urgent),
              ),
            ),
            Align(
              alignment: const Alignment(0, .58),
              child: Semantics(
                liveRegion: announce,
                label: spoken,
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.navy.withValues(alpha: .68),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Text(
                    '${seconds}s',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountdownRingPainter extends CustomPainter {
  const _CountdownRingPainter({required this.fraction, required this.urgent});

  final double fraction;
  final bool urgent;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = (size.shortestSide * .022).clamp(4.0, 7.0).toDouble();
    final radius = size.shortestSide / 2 - stroke / 2;
    final bounds = Rect.fromCircle(center: size.center(Offset.zero), radius: radius);
    final color = urgent ? AppColors.error : AppColors.blue;
    canvas.drawCircle(
      size.center(Offset.zero),
      radius,
      Paint()
        ..color = AppColors.blue.withValues(alpha: .2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (fraction <= 0) return;
    canvas.drawArc(
      bounds,
      -math.pi / 2,
      math.pi * 2 * fraction,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_CountdownRingPainter oldDelegate) =>
      oldDelegate.fraction != fraction || oldDelegate.urgent != urgent;
}
