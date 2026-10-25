import 'package:flutter/material.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/auth/phone/countries.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/caret.dart';
import 'package:frndu_mobile/shared/widgets/inputs/phone_field.dart' show CountryFlagBox;
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// Opens the country picker (02 state Country-Picker). Resolves to the chosen country.
Future<CountryOption?> showCountrySheet(
  BuildContext context, {
  CountryOption? selected,
  List<String> priority = const [],
}) {
  return showFrnduSheet<CountryOption>(
    context,
    builder: (_) => CountrySheet(selected: selected, priority: priority),
  );
}

/// The sheet starts 220 px below the top of the screen, as in the frame.
class CountrySheet extends StatefulWidget {
  const CountrySheet({super.key, this.selected, this.priority = const []});

  final CountryOption? selected;
  final List<String> priority;

  @override
  State<CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<CountrySheet> {
  final _query = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final countries = CountryCatalog.ordered(
      context,
      selected: widget.selected,
      priority: widget.priority,
    ).where((c) => CountryCatalog.matches(context, c, _query.text)).toList();

    return SizedBox(
      height: mq.size.height - 220,
      child: FrnduSheet(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: FText(l.countrySheetTitle, style: AppText.h3),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _SearchField(controller: _query, focusNode: _focus, hint: l.countrySearchHint),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: ListView.builder(
                  padding: EdgeInsets.only(bottom: mq.padding.bottom + mq.viewInsets.bottom),
                  itemCount: countries.length,
                  itemExtent: 56,
                  itemBuilder: (context, i) {
                    final c = countries[i];
                    return _CountryRow(
                      country: c,
                      selected: c == widget.selected,
                      onTap: () => Navigator.of(context).pop(c),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.focusNode, required this.hint});

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final focused = focusNode.hasFocus;
    final empty = controller.text.isEmpty;
    final textTop = 34 - AppText.input.baselineInLine;
    return SizedBox(
      height: 56,
      child: CustomPaint(
        painter: _SearchPainter(shadow: empty && !focused, focused: focused),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 16, top: 18),
              child: LucideIcon(LucideGlyph.search, size: 20, color: AppColors.slate),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: textTop, right: 16),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (empty) IgnorePointer(child: FText(hint, style: AppText.inputHint, maxLines: 1)),
                    // Paint-only shift onto the frame baseline, as FText does (FStyle.paintShift).
                    Transform.translate(
                      offset: Offset(0, AppText.input.paintShift),
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        style: AppText.input.textStyle(),
                        strutStyle: AppText.input.strut,
                        showCursor: false,
                        decoration: const InputDecoration.collapsed(hintText: null),
                        textInputAction: TextInputAction.search,
                        maxLines: 1,
                      ),
                    ),
                    Positioned.fill(
                      child: FieldCaret(
                        controller: controller,
                        focusNode: focusNode,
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

class _SearchPainter extends CustomPainter {
  const _SearchPainter({required this.shadow, required this.focused});

  final bool shadow;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    paintGlass(canvas, svgRRect(rect, size.height / 2), shadow: shadow);
    if (focused) {
      canvas.drawRRect(
        svgRRect(rect.deflate(1), size.height / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.blue,
      );
    }
  }

  @override
  bool shouldRepaint(_SearchPainter old) => old.shadow != shadow || old.focused != focused;
}

class _CountryRow extends StatelessWidget {
  const _CountryRow({required this.country, required this.selected, required this.onTap});

  final CountryOption country;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = country.displayName(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '$name, +${country.dialCode}',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Stack(
            children: [
              if (selected)
                Positioned(
                  left: 12,
                  right: 12,
                  top: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              Positioned(left: 24, top: 20, child: CountryFlagBox(isoCode: country.iso)),
              Positioned(
                left: 60,
                right: selected ? 104 : 72,
                top: 0,
                child: BaselineBox(
                  baseline: 34,
                  style: AppText.bodyMedium,
                  child: FText(name, style: AppText.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
              Positioned(
                right: selected ? 56 : 24,
                top: 0,
                child: BaselineBox(
                  baseline: 34,
                  style: AppText.body,
                  child: FText('+${country.dialCode}', style: AppText.body, maxLines: 1),
                ),
              ),
              if (selected)
                const Positioned(right: 24, top: 16, child: LucideIcon(LucideGlyph.check, color: AppColors.blue)),
            ],
          ),
        ),
      ),
    );
  }
}
