import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// A host's presence (`ONLINE`, `BUSY`, `OFFLINE` on the wire).
enum HostPresence { online, busy, offline }

/// StatusBadge (`status_badge()` of the design generator): 24 high, White 90% with `sh-sm`,
/// a 4 px dot (Success, Coral, Tertiary) at x 12 and the label (12/600 Navy) from x 20.
///
/// A presence change cross-fades in 200 ms (13 Busy-Status-Change), none with reduce motion.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.presence});

  final HostPresence presence;

  static const style = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 18);

  static String labelOf(AppLocalizations l, HostPresence p) => switch (p) {
    HostPresence.online => l.hostsStatusOnline,
    HostPresence.busy => l.hostsStatusBusy,
    HostPresence.offline => l.hostsStatusOffline,
  };

  static Color dotOf(HostPresence p) => switch (p) {
    HostPresence.online => AppColors.success,
    HostPresence.busy => AppColors.coral,
    HostPresence.offline => AppColors.tertiary,
  };

  @override
  Widget build(BuildContext context) {
    final label = labelOf(AppLocalizations.of(context), presence);
    final badge = CustomPaint(
      key: ValueKey(presence),
      painter: const _BadgePainter(),
      child: SizedBox(
        height: 24,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 4, 0),
              child: SizedBox.square(
                dimension: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: dotOf(presence), shape: BoxShape.circle),
                ),
              ),
            ),
            BaselineBox(
              baseline: 16,
              style: style,
              child: FText(label, style: style, color: AppColors.navy, maxLines: 1),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
        layoutBuilder: (current, previous) => Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
        child: badge,
      ),
    );
  }
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rr = svgRRect(Offset.zero & size, 12);
    paintSvgShadow(canvas, rr, AppShadows.small, alpha: 0.9);
    canvas.drawRRect(rr, Paint()..color = AppColors.white.withValues(alpha: 0.9));
  }

  @override
  bool shouldRepaint(_BadgePainter old) => false;
}
