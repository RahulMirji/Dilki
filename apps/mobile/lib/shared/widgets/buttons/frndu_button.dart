import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/feedback/spinner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// `ghostWhite` is the generator's `ghost-white`: no fill, White label (on dark screens).
enum FrnduButtonKind { primary, coral, secondary, ghost, ghostWhite, destructive }

/// The button of the frames (`button()` in the design generator): 56 high, full pill,
/// label 16/700 on the baseline 34 px from the top.
///
/// Primary and coral use the `g-blue` / `g-coral` gradient with a glow and a 10% white
/// highlight on the top half; pressed is flat Blue Pressed; disabled is flat Disabled
/// (when [onPressed] is null); loading keeps the fill and shows the spinner.
class FrnduButton extends StatefulWidget {
  const FrnduButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = FrnduButtonKind.primary,
    this.loading = false,
    this.iconRight,
    this.iconLeft,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final FrnduButtonKind kind;
  final bool loading;
  final LucideGlyph? iconRight;
  final LucideGlyph? iconLeft;
  final double height;

  @override
  State<FrnduButton> createState() => _FrnduButtonState();
}

class _FrnduButtonState extends State<FrnduButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final disabled = widget.onPressed == null && !widget.loading;
    final Color labelColor = switch (kind) {
      FrnduButtonKind.secondary || FrnduButtonKind.ghost => disabled ? AppColors.disabledText : AppColors.blue,
      FrnduButtonKind.ghostWhite => disabled ? AppColors.disabledText : AppColors.white,
      _ => AppColors.white,
    };

    final Widget surface = switch (kind) {
      FrnduButtonKind.secondary => Glass(radius: widget.height / 2),
      FrnduButtonKind.ghost || FrnduButtonKind.ghostWhite => const SizedBox.expand(),
      _ => CustomPaint(
        painter: _FilledButtonPainter(
          kind: kind,
          state: disabled
              ? _FillState.disabled
              : _pressed && kind == FrnduButtonKind.primary
              ? _FillState.pressed
              : _FillState.normal,
        ),
      ),
    };

    final Widget content;
    if (widget.loading) {
      content = Center(
        child: FrnduSpinner(
          color: kind == FrnduButtonKind.secondary || kind == FrnduButtonKind.ghost ? labelColor : AppColors.white,
        ),
      );
    } else {
      final label = FText(widget.label, style: AppText.button, color: labelColor, maxLines: 1);
      final baselineTop = 34 - AppText.button.baselineInLine;
      content = Align(
        alignment: Alignment.topCenter,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.iconLeft != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: LucideIcon(widget.iconLeft!, size: 20, color: labelColor),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Padding(
                padding: EdgeInsets.only(top: baselineTop),
                child: label,
              ),
            ),
            if (widget.iconRight != null) ...[
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: LucideIcon(widget.iconRight!, size: 20, color: labelColor),
              ),
            ],
          ],
        ),
      );
    }

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      onTap: _enabled ? widget.onPressed : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => _setPressed(true) : null,
        onTapUp: _enabled ? (_) => _setPressed(false) : null,
        onTapCancel: _enabled ? () => _setPressed(false) : null,
        onTap: _enabled ? widget.onPressed : null,
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: Stack(fit: StackFit.expand, children: [surface, content]),
        ),
      ),
    );
  }
}

enum _FillState { normal, pressed, disabled }

class _FilledButtonPainter extends CustomPainter {
  _FilledButtonPainter({required this.kind, required this.state});

  final FrnduButtonKind kind;
  final _FillState state;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2;
    final rect = Offset.zero & size;
    final rrect = svgRRect(rect, r);
    switch (state) {
      case _FillState.disabled:
        canvas.drawRRect(rrect, Paint()..color = AppColors.disabledButton);
        return;
      case _FillState.pressed:
        canvas.drawRRect(rrect, Paint()..color = AppColors.bluePressed);
        return;
      case _FillState.normal:
        break;
    }
    if (kind == FrnduButtonKind.destructive) {
      paintSvgShadow(canvas, rrect, AppShadows.glowRed);
      canvas.drawRRect(rrect, Paint()..color = AppColors.error);
    } else {
      final gradient = kind == FrnduButtonKind.coral ? AppGradients.coral : AppGradients.blue;
      final glow = kind == FrnduButtonKind.coral ? AppShadows.glowCoral : AppShadows.glowBlue;
      paintSvgShadow(canvas, rrect, glow, alphaFrom: gradient);
      canvas.drawRRect(rrect, Paint()..shader = gradient.shader(rect));
    }
    // 10% white highlight over the top half (x+1, y+1, w-2, h/2, r-1).
    final hl = svgRRect(Rect.fromLTWH(1, 1, size.width - 2, size.height / 2), r - 1);
    canvas.drawRRect(hl, Paint()..color = AppColors.white.withValues(alpha: 0.10));
  }

  @override
  bool shouldRepaint(_FilledButtonPainter old) => old.kind != kind || old.state != state;
}
