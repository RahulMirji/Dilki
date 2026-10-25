import 'package:country_flags/country_flags.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/caret.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';
import 'package:phone_numbers_parser/metadata.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

enum InputVisualState { normal, error, disabled }

/// The phone input of 02 (`phone_input()`): a 56 px frosted pill; the country segment (flag
/// 24 x 16, dial code 15/500, chevron 20, 1 px divider) opens the country picker; the number
/// is typed from x 116 on the baseline 34. Frosted with a shadow only while empty; 2 px Blue
/// rim when focused, 2 px Error rim on error.
class PhoneField extends StatefulWidget {
  const PhoneField({
    super.key,
    required this.isoCode,
    required this.dialCode,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onCountryTap,
    required this.countrySemanticLabel,
    required this.fieldSemanticLabel,
    this.state = InputVisualState.normal,
    this.onChanged,
    this.inputFormatters = const [],
  });

  /// ISO 3166-1 alpha-2 code of the selected country, or null when none is known yet.
  final String? isoCode;

  /// Dial code without the plus sign, or null when no country is selected.
  final String? dialCode;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final VoidCallback onCountryTap;
  final String countrySemanticLabel;
  final String fieldSemanticLabel;
  final InputVisualState state;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter> inputFormatters;

  @override
  State<PhoneField> createState() => _PhoneFieldState();
}

class _PhoneFieldState extends State<PhoneField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_rebuild);
    widget.focusNode.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(PhoneField old) {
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
    final focused = widget.focusNode.hasFocus;
    final empty = widget.controller.text.isEmpty;
    final error = widget.state == InputVisualState.error;
    final disabled = widget.state == InputVisualState.disabled;
    final Color? rim = error ? AppColors.error : (focused ? AppColors.blue : null);
    final textTop = 34 - AppText.input.baselineInLine;

    final country = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: disabled ? null : widget.onCountryTap,
      child: Semantics(
        button: true,
        label: widget.countrySemanticLabel,
        excludeSemantics: true,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: CountryFlagBox(isoCode: widget.isoCode),
                ),
                const SizedBox(width: 8),
                if (widget.dialCode != null)
                  BaselineBox(
                    baseline: 34,
                    style: AppText.bodyMedium,
                    child: FText('+${widget.dialCode}', style: AppText.bodyMedium, maxLines: 1),
                  ),
                const SizedBox(width: 4),
                const Padding(
                  padding: EdgeInsets.only(top: 18),
                  child: LucideIcon(LucideGlyph.chevronDown, size: 20, color: AppColors.slate),
                ),
                const SizedBox(width: 12),
              ],
            ),
          ),
        ),
      ),
    );

    return SizedBox(
      height: 56,
      child: CustomPaint(
        painter: _PillPainter(shadow: empty && !focused && !error && !disabled, rim: rim, disabled: disabled),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            country,
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Container(width: 1, height: 28, color: AppColors.border),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: textTop, right: 16),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (empty) IgnorePointer(child: FText(widget.hint, style: AppText.inputHint, maxLines: 1)),
                    // Paint-only shift onto the frame baseline, as FText does (FStyle.paintShift).
                    Transform.translate(
                      offset: Offset(0, AppText.input.paintShift),
                      child: Semantics(
                        label: widget.fieldSemanticLabel,
                        child: TextField(
                          controller: widget.controller,
                          focusNode: widget.focusNode,
                          enabled: !disabled,
                          keyboardType: TextInputType.phone,
                          autofillHints: const [AutofillHints.telephoneNumberNational],
                          style: AppText.input.textStyle(color: disabled ? AppColors.disabledText : AppColors.navy),
                          strutStyle: AppText.input.strut,
                          showCursor: false,
                          decoration: const InputDecoration.collapsed(hintText: null),
                          onChanged: widget.onChanged,
                          inputFormatters: widget.inputFormatters,
                          maxLines: 1,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: FieldCaret(
                        controller: widget.controller,
                        focusNode: widget.focusNode,
                        style: AppText.input,
                        top: 56 / 2 - BlinkingCaret.height / 2 - textTop,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillPainter extends CustomPainter {
  const _PillPainter({required this.shadow, required this.rim, required this.disabled});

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
  bool shouldRepaint(_PillPainter old) => old.shadow != shadow || old.rim != rim || old.disabled != disabled;
}

/// A country flag at 24 x 16 with radius 3 and the 0.5 px Border outline the frames draw.
/// With no country it shows the empty Skeleton plate.
class CountryFlagBox extends StatelessWidget {
  const CountryFlagBox({super.key, required this.isoCode});

  final String? isoCode;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      height: 16,
      child: Stack(
        children: [
          if (isoCode != null)
            CountryFlag.fromCountryCode(
              isoCode!,
              theme: const ImageTheme(width: 24, height: 16, shape: RoundedRectangle(3)),
            )
          else
            Container(
              decoration: BoxDecoration(color: AppColors.skeleton, borderRadius: BorderRadius.circular(3)),
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: AppColors.border, width: 0.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Formats typed digits as the national number of [isoCode] ("98765 43210" for India) and
/// limits them to the longest valid length, keeping the cursor after the same digit.
class NationalNumberFormatter extends TextInputFormatter {
  NationalNumberFormatter(this.isoCode);

  final IsoCode isoCode;

  int get maxDigits {
    final lengths = metadataLengthsByIsoCode[isoCode];
    if (lengths == null) return 15;
    final all = <int>[...lengths.mobile, ...lengths.general];
    return all.isEmpty ? 15 : all.reduce((a, b) => a > b ? a : b);
  }

  static String digitsOf(String s) => s.replaceAll(RegExp(r'\D'), '');

  String format(String digits) {
    if (digits.isEmpty) return '';
    return PhoneNumber.parse(digits, destinationCountry: isoCode).formatNsn();
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = digitsOf(newValue.text);
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);
    final formatted = format(digits);
    final cursorDigits = digitsOf(
      newValue.text.substring(0, newValue.selection.end.clamp(0, newValue.text.length)),
    ).length;
    var offset = 0;
    var seen = 0;
    while (offset < formatted.length && seen < cursorDigits) {
      if (RegExp(r'\d').hasMatch(formatted[offset])) seen++;
      offset++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
