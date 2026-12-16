import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/motion/app_motion.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// `ghostWhite` is the generator's `ghost-white`: no fill, White label (on dark screens).
enum DilkiButtonKind { primary, coral, secondary, ghost, ghostWhite, destructive }

/// The button of the frames (`button()` in the design generator): 56 high, full pill,
/// label 16/700 on the baseline 34 px from the top.
///
/// Primary and coral use the `g-blue` / `g-coral` gradient with a glow and a 10% white
/// highlight on the top half; pressed is flat Blue Pressed; disabled is flat Disabled
/// (when [onPressed] is null); loading keeps the fill and shows the spinner.
class DilkiButton extends StatefulWidget {
  const DilkiButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = DilkiButtonKind.primary,
    this.loading = false,
    this.disabledLoading = false,
    this.uploadProgress,
    this.iconRight,
    this.iconLeft,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final DilkiButtonKind kind;
  final bool loading;

  /// A gray loading state that keeps its label visible beside the spinner.
  final bool disabledLoading;

  /// Real upload progress, from 0 to 1, shown as a disabled button filling from the left.
  final double? uploadProgress;
  final LucideGlyph? iconRight;
  final LucideGlyph? iconLeft;
  final double height;

  @override
  State<DilkiButton> createState() => _DilkiButtonState();
}

class _DilkiButtonState extends State<DilkiButton> {
  bool _pressed = false;

  bool get _enabled =>
      widget.onPressed != null && !widget.loading && !widget.disabledLoading && widget.uploadProgress == null;

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final progress = widget.uploadProgress?.clamp(0.0, 1.0).toDouble();
    final disabled = widget.disabledLoading || (widget.onPressed == null && !widget.loading);
    final Color labelColor = widget.disabledLoading
        ? AppColors.slate
        : switch (kind) {
            DilkiButtonKind.secondary || DilkiButtonKind.ghost => disabled ? AppColors.disabledText : AppColors.blue,
            DilkiButtonKind.ghostWhite => disabled ? AppColors.disabledText : AppColors.white,
            _ => AppColors.white,
          };

    final Widget surface = progress != null
        ? const SizedBox.expand()
        : switch (kind) {
            DilkiButtonKind.secondary => Glass(radius: widget.height / 2),
            DilkiButtonKind.ghost || DilkiButtonKind.ghostWhite => const SizedBox.expand(),
            _ => CustomPaint(
              painter: _FilledButtonPainter(
                kind: kind,
                state: disabled
                    ? _FillState.disabled
                    : _pressed && kind == DilkiButtonKind.primary
                    ? _FillState.pressed
                    : _FillState.normal,
              ),
            ),
          };

    // Preserve the 56 dp design baseline while centering labels at other button heights.
    final baselineTop = widget.height / 2 + 6 - AppText.button.baselineInLine;
    final iconTop = (widget.height - 20) / 2;

    Widget busyLabel(Color color, {required bool spinner}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Align(
        alignment: Alignment.topCenter,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (spinner) ...[
              Padding(
                padding: EdgeInsets.only(top: (widget.height - 14) / 2),
                child: DilkiSpinner(color: color, radius: 7),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Padding(
                padding: EdgeInsets.only(top: baselineTop),
                child: FText(
                  widget.label,
                  style: AppText.button,
                  color: color,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final Widget content;
    if (progress != null) {
      content = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        builder: (context, fraction, _) => ClipRRect(
          borderRadius: BorderRadius.circular(widget.height / 2),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: AppColors.disabledButton),
              busyLabel(AppColors.slate, spinner: widget.loading),
              ClipRect(
                clipper: _ButtonProgressClipper(fraction),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _FilledButtonPainter(kind: kind, state: _FillState.normal),
                    ),
                    busyLabel(AppColors.white, spinner: widget.loading),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } else if (widget.loading && widget.disabledLoading) {
      content = busyLabel(labelColor, spinner: true);
    } else if (widget.loading) {
      content = Center(
        child: DilkiSpinner(
          color: kind == DilkiButtonKind.secondary || kind == DilkiButtonKind.ghost ? labelColor : AppColors.white,
        ),
      );
    } else {
      final label = FText(widget.label, style: AppText.button, color: labelColor, maxLines: 1);
      content = Align(
        alignment: Alignment.topCenter,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.iconLeft != null) ...[
              Padding(
                padding: EdgeInsets.only(top: iconTop),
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
                padding: EdgeInsets.only(top: iconTop),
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
        child: PressFeedback(
          enabled: _enabled,
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: Stack(fit: StackFit.expand, children: [surface, content]),
          ),
        ),
      ),
    );
  }
}

class _ButtonProgressClipper extends CustomClipper<Rect> {
  const _ButtonProgressClipper(this.fraction);
  final double fraction;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_ButtonProgressClipper old) => old.fraction != fraction;
}

enum _FillState { normal, pressed, disabled }

class _FilledButtonPainter extends CustomPainter {
  _FilledButtonPainter({required this.kind, required this.state});

  final DilkiButtonKind kind;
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
    if (kind == DilkiButtonKind.destructive) {
      paintSvgShadow(canvas, rrect, AppShadows.glowRed);
      canvas.drawRRect(rrect, Paint()..color = AppColors.error);
    } else {
      final gradient = kind == DilkiButtonKind.coral ? AppGradients.coral : AppGradients.blue;
      final glow = kind == DilkiButtonKind.coral ? AppShadows.glowCoral : AppShadows.glowBlue;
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
