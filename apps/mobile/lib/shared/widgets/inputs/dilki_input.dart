import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/caret.dart';
import 'package:dilki_mobile/shared/widgets/inputs/selection_toolbar.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// How an input looks besides its focus and content.
enum DilkiInputLook { normal, error, disabled }

/// The input box of the frames (`input_box()` in the design generator): 56 high, fully rounded,
/// frosted. It casts the `sh-card` shadow only while it is empty and idle; focused it has a 2 px
/// Blue rim, on error a 2 px Error rim; disabled it is White 35% with a White 60% outline.
class DilkiInputBox extends StatelessWidget {
  const DilkiInputBox({
    super.key,
    required this.empty,
    this.focused = false,
    this.look = DilkiInputLook.normal,
    required this.child,
    this.boxHeight = height,
  });

  final bool empty;
  final bool focused;
  final DilkiInputLook look;
  final Widget child;
  final double boxHeight;

  static const double height = 56;

  /// Left edge of the text without a leading icon, and with one (icon 20 at x 16, then 12).
  static const double textLeft = 16;
  static const double textLeftAfterIcon = 48;

  /// Baseline of the value and the hint (`h / 2 + 6`).
  static const double baseline = 34;

  @override
  Widget build(BuildContext context) {
    final error = look == DilkiInputLook.error;
    final disabled = look == DilkiInputLook.disabled;
    return SizedBox(
      height: boxHeight,
      child: CustomPaint(
        painter: _InputPainter(
          shadow: empty && !focused && look == DilkiInputLook.normal,
          rim: error ? AppColors.error : (focused && !disabled ? AppColors.blue : null),
          disabled: disabled,
        ),
        child: child,
      ),
    );
  }
}

class _InputPainter extends CustomPainter {
  const _InputPainter({required this.shadow, required this.rim, required this.disabled});

  final bool shadow;
  final Color? rim;
  final bool disabled;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = size.height / 2;
    if (disabled) {
      canvas.drawRRect(svgRRect(rect, r), Paint()..color = AppColors.white.withValues(alpha: 0.35));
      canvas.drawRRect(
        svgRRect(rect, r),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = AppColors.white.withValues(alpha: 0.6),
      );
      return;
    }
    paintGlass(canvas, svgRRect(rect, r), shadow: shadow);
    if (rim != null) {
      canvas.drawRRect(
        svgRRect(rect.deflate(1), r),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = rim!,
      );
    }
  }

  @override
  bool shouldRepaint(_InputPainter old) => old.shadow != shadow || old.rim != rim || old.disabled != disabled;
}

/// A single-line text input in the [DilkiInputBox]: the value (16/500 Navy) or the hint (16/400
/// Placeholder) on the baseline 34, an optional 20 px leading icon, and the frames' caret
/// ([FieldCaret]) instead of Flutter's.
class DilkiTextInput extends StatelessWidget {
  const DilkiTextInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.semanticLabel,
    this.look = DilkiInputLook.normal,
    this.leadingGlyph,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters = const [],
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.unfocusedDisplay,
    this.unfocusedSemanticsValue,
    this.sensitive = false,
    this.fieldHeight = DilkiInputBox.height,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final String semanticLabel;
  final DilkiInputLook look;
  final LucideGlyph? leadingGlyph;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter> inputFormatters;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;

  /// What to show instead of the value while the field is not focused (a masked account
  /// number); null shows the value. Tapping still edits the real value. While it shows, screen
  /// readers get [unfocusedSemanticsValue] (or the masked text), never the real value.
  final String? Function(String value)? unfocusedDisplay;

  /// What screen readers read while [unfocusedDisplay] shows ("Account number ending 4521").
  final String Function(String value)? unfocusedSemanticsValue;

  /// A value the keyboard must not correct, suggest or learn (PAN, bank details, UPI ID):
  /// autocorrect, suggestions and the keyboard's personalised learning are off.
  final bool sensitive;
  final double fieldHeight;

  @override
  Widget build(BuildContext context) {
    final disabled = look == DilkiInputLook.disabled;
    final textTop = DilkiInputBox.baseline + (fieldHeight - DilkiInputBox.height) / 2 - AppText.input.baselineInLine;
    return ListenableBuilder(
      listenable: Listenable.merge([controller, focusNode]),
      builder: (context, _) {
        final empty = controller.text.isEmpty;
        final display = empty || focusNode.hasFocus ? null : unfocusedDisplay?.call(controller.text);
        final valueColor = disabled ? AppColors.disabledText : AppColors.navy;
        return DilkiInputBox(
          boxHeight: fieldHeight,
          empty: empty,
          focused: focusNode.hasFocus,
          look: look,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (leadingGlyph != null) ...[
                Padding(
                  padding: EdgeInsets.only(left: 16, top: (fieldHeight - 20) / 2),
                  child: LucideIcon(leadingGlyph!, size: 20, color: AppColors.slate),
                ),
                const SizedBox(width: DilkiInputBox.textLeftAfterIcon - 36),
              ] else
                const SizedBox(width: DilkiInputBox.textLeft),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: textTop, right: 16),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (empty)
                        IgnorePointer(
                          child: FText(hint, style: AppText.inputHint, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      if (display != null)
                        IgnorePointer(
                          child: FText(
                            display,
                            style: AppText.input,
                            color: valueColor,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      // Paint-only shift onto the frame baseline, as FText does (FStyle.paintShift).
                      Transform.translate(
                        offset: Offset(0, AppText.input.paintShift),
                        child: Semantics(
                          label: semanticLabel,
                          // Masked: the field's own node (with the real value) is replaced by one
                          // with the masked value; a tap focuses it, which unmasks it.
                          container: display != null,
                          textField: display != null ? true : null,
                          enabled: display != null ? !disabled : null,
                          value: display == null ? null : unfocusedSemanticsValue?.call(controller.text) ?? display,
                          onTap: display == null || disabled ? null : focusNode.requestFocus,
                          excludeSemantics: display != null,
                          child: TextField(
                            contextMenuBuilder: buildSelectionToolbar,
                            controller: controller,
                            focusNode: focusNode,
                            enabled: !disabled,
                            style: AppText.input.textStyle(
                              color: display == null ? valueColor : valueColor.withValues(alpha: 0),
                            ),
                            strutStyle: AppText.input.strut,
                            showCursor: false,
                            decoration: const InputDecoration.collapsed(hintText: null),
                            keyboardType: keyboardType,
                            textInputAction: textInputAction,
                            textCapitalization: textCapitalization,
                            autofillHints: autofillHints,
                            autocorrect: !sensitive,
                            enableSuggestions: !sensitive,
                            enableIMEPersonalizedLearning: !sensitive,
                            onChanged: onChanged,
                            onSubmitted: onSubmitted,
                            inputFormatters: inputFormatters,
                            maxLines: 1,
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: FieldCaret(
                          controller: controller,
                          focusNode: focusNode,
                          style: AppText.input,
                          top: fieldHeight / 2 - BlinkingCaret.height / 2 - textTop,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// An input-shaped field that opens a picker instead of the keyboard (`input_box()` with
/// `right_icon`): the value or the hint on the baseline 34, a 20 px Slate icon 16 px from the right
/// edge, and an optional [accessory] (the age pill) ending 8 px before the icon. [focused] gives it
/// the Blue rim while its picker is open.
class DilkiPickerField extends StatelessWidget {
  const DilkiPickerField({
    super.key,
    required this.value,
    required this.hint,
    required this.glyph,
    required this.semanticLabel,
    required this.onTap,
    this.focused = false,
    this.look = DilkiInputLook.normal,
    this.accessory,
    this.fieldHeight = DilkiInputBox.height,
  });

  final String? value;
  final String hint;
  final LucideGlyph glyph;
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool focused;
  final DilkiInputLook look;

  /// Vertically centered, right edge 44 px from the field's right edge.
  final Widget? accessory;
  final double fieldHeight;

  /// Height of an [accessory] (the age pill).
  static const double accessoryHeight = 26;

  @override
  Widget build(BuildContext context) {
    final disabled = look == DilkiInputLook.disabled;
    final style = value == null ? AppText.inputHint : AppText.input;
    return Semantics(
      button: true,
      enabled: !disabled,
      label: semanticLabel,
      value: value,
      onTap: disabled ? null : onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: disabled ? null : onTap,
        child: DilkiInputBox(
          boxHeight: fieldHeight,
          empty: value == null,
          focused: focused,
          look: look,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: DilkiInputBox.textLeft,
                right: 44,
                top: 0,
                child: BaselineBox(
                  baseline: DilkiInputBox.baseline + (fieldHeight - DilkiInputBox.height) / 2,
                  style: style,
                  child: FText(
                    value ?? hint,
                    style: style,
                    color: disabled ? AppColors.disabledText : null,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (accessory != null) Positioned(right: 44, top: (fieldHeight - accessoryHeight) / 2, child: accessory!),
              Positioned(
                right: 16,
                top: (fieldHeight - 20) / 2,
                child: LucideIcon(glyph, size: 20, color: AppColors.slate),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
