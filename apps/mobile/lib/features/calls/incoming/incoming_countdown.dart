import 'dart:async';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 18's ring countdown: a 120 x 4 track that empties toward [deadline] and "N s left to
/// answer" under it, Blue / White above 5 s and Coral / Coral Tint from 5 s down. Ticks once a
/// second on its own (in its own [RepaintBoundary]) so the screen does not rebuild.
///
/// The widget is 120 wide; its top is the track's top (the label baseline sits 24 below).
class IncomingCountdown extends ConsumerStatefulWidget {
  const IncomingCountdown({super.key, required this.deadline, required this.total, this.onLightBackground = false});
  final bool onLightBackground;

  final DateTime deadline;

  /// The whole ring time (the track is full at [total] left).
  final Duration total;

  static const double width = 120;

  @override
  ConsumerState<IncomingCountdown> createState() => _IncomingCountdownState();
}

class _IncomingCountdownState extends ConsumerState<IncomingCountdown> {
  Timer? _tick;
  int _lastAnnounced = -1;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  static const _label = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 19, color: AppColors.white);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final leftMs = widget.deadline.difference(now).inMilliseconds;
    final secs = leftMs <= 0 ? 0 : (leftMs / 1000).ceil();
    final totalSecs = widget.total.inSeconds;
    final frac = totalSecs <= 0 ? 0.0 : (secs / totalSecs).clamp(0.0, 1.0);
    final urgent = secs <= 5;
    // Announce every 10 s, then each of the last 5: enough for a screen reader without chatter.
    final announce = secs != _lastAnnounced && (secs % 10 == 0 || urgent);
    if (announce) _lastAnnounced = secs;
    final text = l.incomingSecondsLeft(secs);
    return RepaintBoundary(
      child: SizedBox(
        width: IncomingCountdown.width,
        height: 30,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              top: 0,
              width: IncomingCountdown.width,
              height: 4,
              child: CustomPaint(
                painter: _TrackPainter(frac: frac, urgent: urgent),
              ),
            ),
            // The label is centred on the track and may be wider than it.
            Positioned(
              left: -90,
              right: -90,
              top: 0,
              child: Semantics(
                liveRegion: announce,
                label: text,
                excludeSemantics: true,
                child: BaselineBox(
                  baseline: 24,
                  style: _label,
                  child: FText(
                    text,
                    style: _label,
                    color: widget.onLightBackground
                        ? (urgent ? AppColors.error : AppColors.slate)
                        : urgent
                        ? AppColors.coralTint
                        : AppColors.white,
                    align: TextAlign.center,
                    maxLines: 1,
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

class _TrackPainter extends CustomPainter {
  const _TrackPainter({required this.frac, required this.urgent});

  final double frac;
  final bool urgent;

  @override
  void paint(Canvas canvas, Size size) {
    const r = Radius.circular(2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r),
      Paint()..color = AppColors.white.withValues(alpha: 0.3),
    );
    // The frame rounds the fill width to whole pixels.
    final w = (size.width * frac).roundToDouble();
    if (w <= 0) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, size.height), r),
      Paint()..color = urgent ? AppColors.coral : AppColors.blue,
    );
  }

  @override
  bool shouldRepaint(_TrackPainter old) => old.frac != frac || old.urgent != urgent;
}
