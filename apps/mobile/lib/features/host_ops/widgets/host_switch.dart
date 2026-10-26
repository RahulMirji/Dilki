import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';

/// `switch()` of the design generator: a 52 x 32 track (64 x 36 when [large]) with a White knob
/// 6 px smaller than the track and `sh-sm`. Off is Disabled Button; [disabled] draws the whole
/// switch at 45% and ignores taps. The touch area is 48 high and 8 px wider than the track.
class HostSwitch extends StatelessWidget {
  const HostSwitch({
    super.key,
    required this.on,
    required this.label,
    required this.onChanged,
    this.color = AppColors.blue,
    this.large = false,
    this.disabled = false,
  });

  final bool on;
  final String label;
  final ValueChanged<bool>? onChanged;
  final Color color;
  final bool large;
  final bool disabled;

  static const double touchHeight = 48;

  Size get trackSize => large ? const Size(64, 36) : const Size(52, 32);

  @override
  Widget build(BuildContext context) {
    final cb = disabled ? null : onChanged;
    final track = trackSize;
    return Semantics(
      toggled: on,
      label: label,
      enabled: cb != null,
      onTap: cb == null ? null : () => cb(!on),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: cb == null ? null : () => cb(!on),
        child: SizedBox(
          width: track.width + 8,
          height: touchHeight,
          child: Center(
            child: Opacity(
              opacity: disabled ? 0.45 : 1,
              child: SizedBox.fromSize(
                size: track,
                child: CustomPaint(
                  painter: _SwitchPainter(on: on, color: color),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchPainter extends CustomPainter {
  const _SwitchPainter({required this.on, required this.color});

  final bool on;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      svgRRect(Offset.zero & size, size.height / 2),
      Paint()..color = on ? color : AppColors.disabledButton,
    );
    final knob = size.height - 6;
    final cx = on ? size.width - 3 - knob / 2 : 3 + knob / 2;
    final rr = RRect.fromRectAndRadius(
      Rect.fromCircle(center: Offset(cx, size.height / 2), radius: knob / 2),
      Radius.circular(knob / 2),
    );
    paintSvgShadow(canvas, rr, AppShadows.small);
    canvas.drawRRect(rr, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_SwitchPainter old) => old.on != on || old.color != color;
}
