import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens 01.1 Language Sheet (from 01, 40 and 00.1).
Future<void> showLanguageSheet(BuildContext context) =>
    showDilkiSheet<void>(context, builder: (_) => const LanguageSheet());

/// 01.1: choosing a language applies it (the row shows a spinner while it does) and closes
/// the sheet. Each language is named in itself, with its English name under it when that is
/// different (from each language's own ARB file).
class LanguageSheet extends ConsumerStatefulWidget {
  const LanguageSheet({super.key});

  @override
  ConsumerState<LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends ConsumerState<LanguageSheet> {
  Locale? _pressed;
  Locale? _switching;

  Future<void> _choose(Locale locale) async {
    final current = ref.read(localeControllerProvider);
    if (locale == current || _switching != null) {
      unawaited(Navigator.of(context).maybePop());
      return;
    }
    setState(() {
      _pressed = null;
      _switching = locale;
    });
    final started = DateTime.now();
    await ref.read(localeControllerProvider.notifier).set(locale);
    // Keep the spinner up for the 200 ms the design shows, so the change reads as intended.
    final left = const Duration(milliseconds: 200) - DateTime.now().difference(started);
    if (left > Duration.zero) await Future<void>.delayed(left);
    if (mounted) unawaited(Navigator.of(context).maybePop());
  }

  @override
  Widget build(BuildContext context) {
    return LanguageSheetView(
      title: AppLocalizations.of(context).languageSheetTitle,
      current: ref.watch(localeControllerProvider),
      pressed: _pressed,
      switching: _switching,
      onPressed: (l) => setState(() => _pressed = l),
      onSelect: (l) => unawaited(_choose(l)),
    );
  }
}

class LanguageSheetView extends StatelessWidget {
  const LanguageSheetView({
    super.key,
    required this.title,
    required this.current,
    this.pressed,
    this.switching,
    this.onPressed,
    required this.onSelect,
  });

  final String title;
  final Locale current;
  final Locale? pressed;
  final Locale? switching;
  final ValueChanged<Locale?>? onPressed;
  final ValueChanged<Locale> onSelect;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final selected = switching ?? current;
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FText(title, style: AppText.h3),
            const SizedBox(height: 16),
            for (final (i, locale) in kLanguageOrder.indexed) ...[
              if (i > 0) const SizedBox(height: 8),
              _LanguageRow(
                locale: locale,
                selected: locale == selected,
                pressed: locale == pressed && locale != selected,
                loading: locale == switching,
                onPressed: onPressed,
                onSelect: onSelect,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.locale,
    required this.selected,
    required this.pressed,
    required this.loading,
    required this.onPressed,
    required this.onSelect,
  });

  final Locale locale;
  final bool selected;
  final bool pressed;
  final bool loading;
  final ValueChanged<Locale?>? onPressed;
  final ValueChanged<Locale> onSelect;

  @override
  Widget build(BuildContext context) {
    final names = lookupAppLocalizations(locale);
    final native = names.languageNativeName;
    final english = names.languageEnglishName;
    final twoLines = english != native;
    final fill = selected ? AppColors.blueTint : (pressed ? AppColors.skeleton : AppColors.white);

    return Semantics(
      button: true,
      selected: selected,
      label: twoLines ? '$native, $english' : native,
      onTap: () => onSelect(locale),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => onPressed?.call(locale),
        onTapCancel: () => onPressed?.call(null),
        onTap: () => onSelect(locale),
        child: Container(
          height: 64,
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(12)),
          child: Stack(
            children: [
              Positioned(
                left: 16,
                right: 64,
                top: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BaselineBox(
                      baseline: twoLines ? 28 : 37,
                      style: AppText.bodyMedium,
                      child: FText(native, style: AppText.bodyMedium, maxLines: 1),
                    ),
                    if (twoLines)
                      BaselineBox(
                        baseline: 47 - 28 - (AppText.bodyMedium.lineHeight - AppText.bodyMedium.baselineInLine),
                        style: AppText.caption,
                        child: FText(english, style: AppText.caption, maxLines: 1),
                      ),
                  ],
                ),
              ),
              if (loading)
                // Frame: ring centered 28 px from the right edge and 32 px from the top.
                const Positioned(
                  right: 28 - 10.2,
                  top: 32 - 10.2,
                  child: DilkiSpinner(color: AppColors.blue),
                )
              else if (selected)
                const Positioned(right: 16, top: 20, child: LucideIcon(LucideGlyph.check, color: AppColors.blue)),
            ],
          ),
        ),
      ),
    );
  }
}
