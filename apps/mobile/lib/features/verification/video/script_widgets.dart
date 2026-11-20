import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// The 08 script card (`script_card()` in `_gen/screens_c.py`): a White card, 1.5 px Card
/// Border (Blue while recording), the file icon and a caption, then one 40 px row per line on a
/// 44 px pitch. While recording ([current] set) the line to read now sits on a Blue Tint band
/// with a 3 px Blue bar; lines read are Tertiary, the next ones Slate. A line that wraps (long
/// Hindi, larger text) grows its row.
class ScriptCard extends StatelessWidget {
  const ScriptCard({super.key, required this.sentences, required this.current});

  final List<String> sentences;
  final int? current;

  /// 18/600 on a 28 line: one size above the H4 so the host reads it at arm's length.
  static const lineStyle = FStyle(size: 18, weight: FontWeight.w600, lineHeight: 28);
  static final _captionStyle = AppText.caption;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = current;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: now == null ? AppColors.cardBorder : AppColors.blue, width: 1.5),
      ),
      // Offsets are from the card's outer edge; the 1.5 px border insets the child.
      padding: const EdgeInsets.fromLTRB(14.5, 0, 14.5, 10.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 40 - 1.5,
            child: Stack(
              children: [
                const Positioned(
                  left: 1.5,
                  top: 12.5,
                  child: LucideIcon(LucideGlyph.fileText, color: AppColors.blue, size: 18),
                ),
                Positioned(
                  left: 27.5,
                  right: 0,
                  top: 0,
                  child: BaselineBox(
                    baseline: 26.4 - 1.5,
                    style: _captionStyle,
                    child: FText(
                      now == null ? l.verifyScriptCardTitle : l.verifyScriptNow,
                      style: _captionStyle,
                      color: now == null ? AppColors.slate : AppColors.blue,
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final (i, line) in sentences.indexed) ...[
            if (i > 0) const SizedBox(height: 4),
            _Line(text: line, state: _stateOf(i, now)),
          ],
        ],
      ),
    );
  }

  static _LineState _stateOf(int i, int? now) {
    if (now == null) return _LineState.idle;
    if (i < now) return _LineState.read;
    if (i == now) return _LineState.now;
    return _LineState.next;
  }
}

enum _LineState { idle, read, now, next }

class _Line extends StatelessWidget {
  const _Line({required this.text, required this.state});
  final String text;
  final _LineState state;

  @override
  Widget build(BuildContext context) {
    final now = state == _LineState.now;
    final color = switch (state) {
      _LineState.idle || _LineState.now => AppColors.navy,
      _LineState.read => AppColors.tertiary,
      _LineState.next => AppColors.slate,
    };
    const style = ScriptCard.lineStyle;
    return Semantics(
      liveRegion: now,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        decoration: now ? BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(12)) : null,
        child: Stack(
          children: [
            if (now)
              Positioned(
                left: 0,
                top: 8,
                bottom: 8,
                child: Container(
                  width: 3,
                  decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(1.5)),
                ),
              ),
            // Baseline 25 px from the row top, the text 15 px in (x 55 in the frame).
            Padding(
              padding: EdgeInsets.only(left: 15, right: 8, top: 25 - style.baselineInLine, bottom: 6),
              child: FText(text, style: style, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// The steps strip of Ready (`steps_strip()`): an 82 px glass card with three columns, each a
/// 32 px Blue Tint circle with an 18 px Blue icon and a 12/500 Navy label under it.
class ScriptSteps extends StatelessWidget {
  const ScriptSteps({super.key, required this.seconds});
  final int seconds;

  static final _labelStyle = AppText.caption.copyWith(color: AppColors.navy);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final steps = [
      (LucideGlyph.sun, l.verifyScriptStepLight, l.verifyScriptStepLightHint),
      (LucideGlyph.mic, l.verifyScriptStepRead, l.verifyScriptStepReadHint),
      (LucideGlyph.clock, l.verifyScriptStepTime(seconds), l.verifyScriptStepTimeHint),
    ];
    return Glass(
      radius: 20,
      shadow: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 82),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (glyph, label, hint) in steps)
              Expanded(
                child: Semantics(
                  label: '$label. $hint',
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 10),
                    child: Column(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
                          child: LucideIcon(glyph, color: AppColors.blue, size: 18),
                        ),
                        BaselineBox(
                          baseline: 64.4 - 44,
                          style: _labelStyle,
                          child: FText(label, style: _labelStyle, align: TextAlign.center),
                        ),
                      ],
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

/// The script language chip, centred in the TopBar (`lang_chip()`): 35 px White pill with a
/// Border edge, the languages icon, the language in itself and, when it can change, a chevron.
class ScriptLanguageChip extends StatelessWidget {
  const ScriptLanguageChip({super.key, required this.language, required this.onTap});
  final ScriptLanguage language;
  final VoidCallback? onTap;

  static final _style = AppText.label;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      button: onTap != null,
      label: l.verifyScriptLanguageChange(language.nativeName),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 35,
          padding: EdgeInsets.only(left: 11.5, right: onTap != null ? 9.5 : 9.5),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(17.5),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 7.5),
                child: LucideIcon(LucideGlyph.languages, color: AppColors.blue, size: 18),
              ),
              const SizedBox(width: 6),
              BaselineBox(
                baseline: 78.9 - 58,
                style: _style,
                child: FText(language.nativeName, style: _style, maxLines: 1),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 2),
                const Padding(
                  padding: EdgeInsets.only(top: 7.5),
                  child: LucideIcon(LucideGlyph.chevronDown, color: AppColors.slate, size: 18),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The 3-2-1 before the take, centred on the viewfinder: a 112 px Navy 48% disc with the
/// number in 56/700 White.
class CountdownBadge extends StatelessWidget {
  const CountdownBadge({super.key, required this.left});
  final int left;

  static const _style = FStyle(size: 56, weight: FontWeight.w700, lineHeight: 64, color: AppColors.white);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      label: l.verifyScriptCountdown(left),
      excludeSemantics: true,
      child: Container(
        width: 112,
        height: 112,
        decoration: BoxDecoration(color: AppColors.navy.withValues(alpha: 0.48), shape: BoxShape.circle),
        child: BaselineBox(
          baseline: 56 + 15.68,
          style: _style,
          child: FText('$left', style: _style, align: TextAlign.center),
        ),
      ),
    );
  }
}

/// 08 Language-Sheet (`script_language_sheet()`): title, hint, one row per script language
/// (the name in itself, the English name under it when different; the selected row Blue Tint
/// with a check, as in 01.1) and Continue.
class ScriptLanguageSheet extends StatelessWidget {
  const ScriptLanguageSheet({
    super.key,
    required this.languages,
    required this.selected,
    required this.onSelect,
    required this.onContinue,
  });

  final List<ScriptLanguage> languages;
  final String selected;
  final ValueChanged<String> onSelect;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 28, 24, 16 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: FText(l.verifyScriptLanguageTitle, style: AppText.h3)),
            const SizedBox(height: 6),
            FText(l.verifyScriptLanguageBody, style: AppText.body),
            const SizedBox(height: 16),
            for (final (i, lang) in languages.indexed) ...[
              if (i > 0) const SizedBox(height: 8),
              _LanguageRow(language: lang, selected: lang.code == selected, onTap: () => onSelect(lang.code)),
            ],
            const SizedBox(height: 20),
            DilkiButton(label: l.verifyScriptLanguageContinue, onPressed: onContinue),
          ],
        ),
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({required this.language, required this.selected, required this.onTap});
  final ScriptLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final twoLines = language.name != language.nativeName;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      label: twoLines ? '${language.nativeName}, ${language.name}' : language.nativeName,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: selected ? AppColors.blueTint : AppColors.white,
            borderRadius: BorderRadius.circular(12),
          ),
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
                      child: FText(language.nativeName, style: AppText.bodyMedium, maxLines: 1),
                    ),
                    if (twoLines)
                      BaselineBox(
                        baseline: 47 - 28 - (AppText.bodyMedium.lineHeight - AppText.bodyMedium.baselineInLine),
                        style: AppText.caption,
                        child: FText(language.name, style: AppText.caption, maxLines: 1),
                      ),
                  ],
                ),
              ),
              if (selected)
                const Positioned(right: 16, top: 20, child: LucideIcon(LucideGlyph.check, color: AppColors.blue)),
            ],
          ),
        ),
      ),
    );
  }
}
