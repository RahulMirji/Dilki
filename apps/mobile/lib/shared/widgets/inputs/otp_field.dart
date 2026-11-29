import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/inputs/caret.dart';
import 'package:dilki_mobile/shared/widgets/inputs/selection_toolbar.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum OtpFieldState { normal, error, disabled }

/// The OTP field (`otp_boxes()`): [length] boxes of 50 x 56, radius 14, 8 px apart, centered.
/// Where the row does not fit (6 boxes need 340 px), the boxes share the width instead.
/// Frosted boxes; the box that takes the next digit has a 2 px Blue rim and a caret; errors
/// put a 2 px Error rim on every box; disabled (lockout) boxes are flat Card Border.
///
/// One hidden text field carries the input, so paste, SMS autofill (`oneTimeCode`) and the
/// numeric keyboard all work.
class OtpField extends StatefulWidget {
  const OtpField({
    super.key,
    required this.length,
    required this.controller,
    required this.focusNode,
    this.state = OtpFieldState.normal,
    this.onChanged,
    required this.semanticLabel,
    this.autofocus = false,
  });

  final int length;
  final TextEditingController controller;
  final FocusNode focusNode;
  final OtpFieldState state;
  final ValueChanged<String>? onChanged;
  final String semanticLabel;

  /// 03 opens with the first box focused (frame Empty), so the keyboard comes up at once.
  final bool autofocus;

  @override
  State<OtpField> createState() => _OtpFieldState();
}

class _OtpFieldState extends State<OtpField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_rebuild);
    widget.focusNode.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(OtpField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_rebuild);
      widget.controller.addListener(_rebuild);
    }
    if (old.focusNode != widget.focusNode) {
      old.focusNode.removeListener(_rebuild);
      widget.focusNode.addListener(_rebuild);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_rebuild);
    widget.focusNode.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final digits = widget.controller.text;
    final disabled = widget.state == OtpFieldState.disabled;
    final focusIndex = widget.focusNode.hasFocus && !disabled && digits.length < widget.length ? digits.length : null;
    return LayoutBuilder(
      builder: (context, c) {
        final gaps = (widget.length - 1) * _gap;
        final boxWidth = ((c.maxWidth - gaps) / widget.length).clamp(0.0, _boxWidth);
        return _build(digits, disabled, focusIndex, boxWidth, widget.length * boxWidth + gaps);
      },
    );
  }

  static const double _boxWidth = 50;
  static const double _gap = 8;

  Widget _build(String digits, bool disabled, int? focusIndex, double boxWidth, double width) {
    final boxes = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.length; i++) ...[
          if (i > 0) const SizedBox(width: _gap),
          _OtpBox(
            width: boxWidth,
            digit: i < digits.length ? digits[i] : null,
            focused: focusIndex == i,
            state: widget.state,
          ),
        ],
      ],
    );

    return Center(
      child: SizedBox(
        width: width,
        height: 56,
        child: Stack(
          children: [
            boxes,
            Positioned.fill(
              // alwaysIncludeSemantics: the invisible field is the real, focusable input for
              // screen readers (review M-03).
              child: Opacity(
                opacity: 0,
                alwaysIncludeSemantics: true,
                child: Semantics(
                  label: widget.semanticLabel,
                  child: TextField(
                    contextMenuBuilder: buildSelectionToolbar,
                    controller: widget.controller,
                    focusNode: widget.focusNode,
                    enabled: !disabled,
                    autofocus: widget.autofocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(widget.length),
                    ],
                    showCursor: false,
                    enableInteractiveSelection: false,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(border: InputBorder.none, counterText: '', isCollapsed: true),
                    onChanged: widget.onChanged,
                    style: const TextStyle(color: Colors.transparent),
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

class _OtpBox extends StatelessWidget {
  const _OtpBox({required this.width, required this.digit, required this.focused, required this.state});

  final double width;
  final String? digit;
  final bool focused;
  final OtpFieldState state;

  @override
  Widget build(BuildContext context) {
    final disabled = state == OtpFieldState.disabled;
    final Color? rim = state == OtpFieldState.error ? AppColors.error : (focused && !disabled ? AppColors.blue : null);
    return SizedBox(
      width: width,
      height: 56,
      child: CustomPaint(
        painter: _BoxPainter(disabled: disabled, rim: rim),
        child: Stack(
          children: [
            if (digit != null)
              Positioned.fill(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: BaselineBox(
                    baseline: 36,
                    style: AppText.otpDigit,
                    child: FText(
                      digit!,
                      style: AppText.otpDigit,
                      color: disabled ? AppColors.disabledText : AppColors.navy,
                    ),
                  ),
                ),
              )
            else if (focused && state == OtpFieldState.normal)
              Positioned(left: (width - BlinkingCaret.width) / 2, top: 17, child: const BlinkingCaret()),
          ],
        ),
      ),
    );
  }
}

class _BoxPainter extends CustomPainter {
  const _BoxPainter({required this.disabled, required this.rim});

  final bool disabled;
  final Color? rim;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (disabled) {
      canvas.drawRRect(svgRRect(rect, 14), Paint()..color = AppColors.cardBorder);
    } else {
      paintGlass(canvas, svgRRect(rect, 14), shadow: false);
    }
    if (rim != null) {
      canvas.drawRRect(
        svgRRect(rect.deflate(1), 14),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = rim!,
      );
    }
  }

  @override
  bool shouldRepaint(_BoxPainter old) => old.disabled != disabled || old.rim != rim;
}
