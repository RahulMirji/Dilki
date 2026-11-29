import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/selection_toolbar.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _fieldRadius = BorderRadius.all(Radius.circular(28));
const _fieldBorder = OutlineInputBorder(borderRadius: _fieldRadius, borderSide: BorderSide.none);

/// Frosted profile fields keep a 56 dp minimum and grow with accessibility text settings.
class ProfileTextInput extends StatelessWidget {
  const ProfileTextInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.label,
    required this.onChanged,
    this.error = false,
    this.inputFormatters = const [],
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.enabled = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final String label;
  final ValueChanged<String> onChanged;
  final bool error;
  final List<TextInputFormatter> inputFormatters;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: CustomPaint(
      painter: const GlassPainter(radius: 28),
      child: TextField(
        contextMenuBuilder: buildSelectionToolbar,
        enabled: enabled,
        controller: controller,
        focusNode: focusNode,
        style: AppText.input.textStyle(),
        strutStyle: AppText.input.strut,
        cursorColor: AppColors.blue,
        textInputAction: TextInputAction.done,
        textCapitalization: textCapitalization,
        inputFormatters: inputFormatters,
        autofillHints: autofillHints,
        onChanged: onChanged,
        scrollPadding: const EdgeInsets.all(24),
        decoration: InputDecoration(
          isDense: true,
          filled: false,
          hintText: hint,
          hintStyle: AppText.inputHint.textStyle(text: hint),
          constraints: const BoxConstraints(minHeight: 56),
          contentPadding: const EdgeInsets.all(16),
          border: _fieldBorder,
          enabledBorder: error
              ? _fieldBorder.copyWith(borderSide: const BorderSide(color: AppColors.error))
              : _fieldBorder,
          focusedBorder: _fieldBorder.copyWith(
            borderSide: BorderSide(color: error ? AppColors.error : AppColors.blue, width: 2),
          ),
        ),
      ),
    ),
  );
}

/// Picker value, age accessory and icon use a row so they never paint over one another.
class ProfilePickerField extends StatelessWidget {
  const ProfilePickerField({
    super.key,
    required this.value,
    required this.hint,
    required this.glyph,
    required this.label,
    required this.onTap,
    this.focused = false,
    this.accessory,
  });

  final String? value;
  final String hint;
  final LucideGlyph glyph;
  final String label;
  final VoidCallback? onTap;
  final bool focused;
  final Widget? accessory;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: label,
    value: value,
    onTap: onTap,
    excludeSemantics: true,
    child: CustomPaint(
      painter: const GlassPainter(radius: 28),
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: _fieldRadius,
          side: focused ? const BorderSide(color: AppColors.blue, width: 2) : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: _fieldRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: FText(
                      value ?? hint,
                      style: value == null ? AppText.inputHint : AppText.input,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (accessory != null) ...[const SizedBox(width: 8), accessory!],
                  const SizedBox(width: 8),
                  LucideIcon(glyph, size: 20, color: AppColors.slate),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Rounded brand-gradient action; disabled and saving states retain the existing screen's behavior.
class ProfileSubmitButton extends StatelessWidget {
  const ProfileSubmitButton({super.key, required this.label, required this.onPressed, required this.loading});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: loading,
    button: true,
    enabled: onPressed != null && !loading,
    label: label,
    onTap: onPressed != null && !loading ? onPressed : null,
    excludeSemantics: true,
    child: CustomPaint(
      painter: _ProfileActionPainter(enabled: onPressed != null || loading),
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: Colors.transparent,
          disabledForegroundColor: AppColors.slate,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: _fieldRadius),
        ),
        child: loading
            ? const DilkiSpinner(color: AppColors.white)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: FText(
                      label,
                      style: AppText.button,
                      color: onPressed == null ? AppColors.slate : AppColors.white,
                      align: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 12),
                  LucideIcon(
                    LucideGlyph.arrowRight,
                    size: 24,
                    color: onPressed == null ? AppColors.slate : AppColors.white,
                  ),
                ],
              ),
      ),
    ),
  );
}

class _ProfileActionPainter extends CustomPainter {
  const _ProfileActionPainter({required this.enabled});

  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = svgRRect(rect, size.height / 2);
    if (enabled) {
      paintSvgShadow(canvas, shape, AppShadows.glowBlue, alphaFrom: AppGradients.blue);
      canvas.drawRRect(shape, Paint()..shader = AppGradients.blue.shader(rect));
    } else {
      canvas.drawRRect(shape, Paint()..color = AppColors.disabledButton);
    }
  }

  @override
  bool shouldRepaint(_ProfileActionPainter oldDelegate) => oldDelegate.enabled != enabled;
}

/// Wrapping feedback uses the reference's rounded shape and the shared brand tints.
class ProfileStatusBanner extends StatelessWidget {
  const ProfileStatusBanner({super.key, required this.message, required this.offline});

  final String message;
  final bool offline;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: message,
    excludeSemantics: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: (offline ? AppColors.blueTint : AppColors.coralTint).withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.9)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              LucideIcon(
                offline ? LucideGlyph.wifiOff : LucideGlyph.alertCircle,
                size: 20,
                color: offline ? AppColors.blue : AppColors.error,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FText(message, style: AppText.caption, color: AppColors.navy, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
