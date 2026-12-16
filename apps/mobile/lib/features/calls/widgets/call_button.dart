import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/motion/app_motion.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// The looks of a round call control (`call_btn()` and `dark_btn()` of the design generator).
enum CallButtonKind {
  /// Frosted glass circle, Navy 24 px icon (Mute, Speaker on 17).
  glass,

  /// Blue gradient with the Blue glow, White 24 px icon (a control that is on).
  on,

  /// Blue gradient with the Blue glow, White 28 px icon (Accept on 18).
  accept,

  /// Error red with the red glow, White 28 px icon (Cancel Call, Decline, End Call).
  end,

  /// White 16% over video with a White 45% 1.2 px rim, White 22 px icon (Message, Audio Only on 18).
  dark,
}

/// A round call control with its label under it. The widget is [width] wide and its top is the
/// top of the circle, so place it with `Positioned(left: cx - width / 2, top: cy - diameter / 2)`.
/// The label baseline sits [labelBaseline] below the circle's bottom (22 for `call_btn`, 22 for
/// `dark_btn` 48 px buttons too: `cy + 58 - (72 - d) / 2`).
class CallButton extends StatelessWidget {
  const CallButton({
    super.key,
    required this.glyph,
    required this.label,
    required this.onPressed,
    this.kind = CallButtonKind.glass,
    this.diameter = 64,
    this.width = 100,
    this.labelStyle = _label,
    this.labelColor = AppColors.slate,
    this.labelBaseline = 22,
    this.loading = false,
    this.showLabel = true,
  });

  final LucideGlyph glyph;

  /// The visible label, and the control's semantics label.
  final String label;
  final VoidCallback? onPressed;
  final CallButtonKind kind;
  final double diameter;
  final double width;
  final FStyle labelStyle;
  final Color labelColor;
  final double labelBaseline;

  /// A spinner instead of the icon (18 Accepting); taps are ignored.
  final bool loading;

  /// False draws the circle only (the label is still the semantics label).
  final bool showLabel;

  static const _label = FStyle(size: 14, weight: FontWeight.w500, lineHeight: 20, color: AppColors.slate);

  /// `dark_btn()` label: 13/500 White.
  static const darkLabel = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 19, color: AppColors.white);

  double get _iconSize => switch (kind) {
    CallButtonKind.glass || CallButtonKind.on => 24,
    CallButtonKind.accept || CallButtonKind.end => 28,
    CallButtonKind.dark => 22,
  };

  Color get _iconColor => kind == CallButtonKind.glass ? AppColors.navy : AppColors.white;

  @override
  Widget build(BuildContext context) {
    final d = diameter;
    final enabled = onPressed != null && !loading;
    // At least 48 x 48 to tap, without moving any pixel.
    final hit = d < 48 ? 48.0 : d;
    final circle = SizedBox.square(
      dimension: d,
      child: CustomPaint(
        painter: _CallButtonPainter(kind),
        child: Center(
          child: loading
              ? const DilkiSpinner(color: AppColors.white, radius: 12)
              : AnimatedSwitcher(
                  duration: AppMotion.duration(context, AppMotion.quick),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeOutCubic,
                  child: LucideIcon(glyph, key: ValueKey(glyph), size: _iconSize, color: _iconColor),
                ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: enabled ? onPressed : null,
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: enabled ? onPressed : null,
              child: SizedBox(
                width: hit,
                height: d,
                child: PressFeedback(
                  enabled: enabled,
                  child: Center(child: circle),
                ),
              ),
            ),
            if (showLabel)
              BaselineBox(
                baseline: labelBaseline,
                style: labelStyle,
                child: FText(
                  label,
                  style: labelStyle,
                  color: labelColor,
                  align: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CallButtonPainter extends CustomPainter {
  const _CallButtonPainter(this.kind);

  final CallButtonKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = svgRRect(rect, size.width / 2);
    switch (kind) {
      case CallButtonKind.glass:
        paintGlass(canvas, rrect);
      case CallButtonKind.on || CallButtonKind.accept:
        paintSvgShadow(canvas, rrect, AppShadows.glowBlue, alphaFrom: AppGradients.blue);
        canvas.drawRRect(rrect, Paint()..shader = AppGradients.blue.shader(rect));
      case CallButtonKind.end:
        paintSvgShadow(canvas, rrect, AppShadows.glowRed);
        canvas.drawRRect(rrect, Paint()..color = AppColors.error);
      case CallButtonKind.dark:
        canvas.drawRRect(rrect, Paint()..color = AppColors.white.withValues(alpha: 0.16));
        canvas.drawRRect(
          rrect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = AppColors.white.withValues(alpha: 0.45),
        );
    }
  }

  @override
  bool shouldRepaint(_CallButtonPainter old) => old.kind != kind;
}
