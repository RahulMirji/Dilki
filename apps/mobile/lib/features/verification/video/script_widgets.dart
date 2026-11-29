import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// Setup has no challenge yet. The actual API script replaces this card after language choice.
class PendingScriptCard extends StatelessWidget {
  const PendingScriptCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const LucideIcon(LucideGlyph.fileText, color: AppColors.blue, size: 18),
              const SizedBox(width: 8),
              Expanded(child: FText(l.verifyScriptCardTitle, style: AppText.caption)),
            ],
          ),
          const SizedBox(height: 12),
          FText(l.verifyScriptPending, style: AppText.body),
        ],
      ),
    );
  }
}

/// The approved capture script card: White, with a fine border, file icon and caption.
/// While recording ([current] set) the line to read now sits on a Blue Tint band
/// with a 3 px Blue bar; lines read are Tertiary, the next ones Slate. A line that wraps (long
/// Hindi, larger text) grows its row.
class ScriptCard extends StatelessWidget {
  const ScriptCard({super.key, required this.sentences, required this.current});

  final List<String> sentences;
  final int? current;

  /// Readable paragraphs, with the server-issued verification code emphasized separately.
  static const lineStyle = FStyle(size: 16, weight: FontWeight.w600, lineHeight: 24);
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const LucideIcon(LucideGlyph.fileText, color: AppColors.blue, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: FText(
                  now == null ? l.verifyScriptCardTitle : l.verifyScriptNow,
                  style: _captionStyle,
                  color: now == null ? AppColors.slate : AppColors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final (i, line) in sentences.indexed) ...[
            if (i > 0) const SizedBox(height: 12),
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
        decoration: now ? BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(12)) : null,
        child: Stack(
          children: [
            if (now)
              Positioned(
                left: 0,
                top: 4,
                bottom: 4,
                child: Container(
                  width: 3,
                  decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(1.5)),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: FText.rich(
                TextSpan(children: _codeSpans(color)),
                style: style,
                color: color,
                semanticsLabel: text,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Style the four-digit challenge without changing or reconstructing the API's script.
  List<TextSpan> _codeSpans(Color color) {
    final spans = <TextSpan>[];
    var start = 0;
    for (final match in RegExp(r'\b[0-9]{4}\b').allMatches(text)) {
      spans.add(TextSpan(text: text.substring(start, match.start)));
      spans.add(
        TextSpan(
          text: match.group(0),
          style: TextStyle(color: state == _LineState.read ? color : AppColors.blue, fontWeight: FontWeight.w700),
        ),
      );
      start = match.end;
    }
    spans.add(TextSpan(text: text.substring(start)));
    return spans;
  }
}

/// The script language chip at the TopBar's right edge: 35 px White pill with a
/// Border edge, the languages icon, the language in itself and, when it can change, a chevron.
class ScriptLanguageChip extends StatelessWidget {
  const ScriptLanguageChip({super.key, required this.language, required this.onTap, this.compact = false});
  final ScriptLanguage language;
  final VoidCallback? onTap;
  final bool compact;

  static final _style = AppText.label;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: 48, maxWidth: MediaQuery.sizeOf(context).width - 100),
      child: Semantics(
        button: onTap != null,
        label: l.verifyScriptLanguageChange(language.nativeName),
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              constraints: BoxConstraints(minHeight: 35, minWidth: compact ? 48 : 0),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(17.5),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const LucideIcon(LucideGlyph.languages, color: AppColors.blue, size: 18),
                  if (!compact) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: FText(language.nativeName, style: _style, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  if (!compact && onTap != null) ...[
                    const SizedBox(width: 2),
                    const LucideIcon(LucideGlyph.chevronDown, color: AppColors.slate, size: 18),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps the first heading line level with navigation, yielding label space to long copy.
class ScriptLanguageHeader extends StatelessWidget {
  const ScriptLanguageHeader({
    super.key,
    required this.leading,
    required this.language,
    this.title,
    this.onChangeLanguage,
  });

  final Widget leading;
  final ScriptLanguage? language;
  final String? title;
  final VoidCallback? onChangeLanguage;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final text = title;
      final hasTitle = text != null && text.isNotEmpty;
      final scaler = MediaQuery.textScalerOf(context);
      final direction = Directionality.of(context);
      final heading = TextPainter(
        text: TextSpan(
          text: text,
          style: text == null ? AppText.h4.textStyle() : AppText.h4.textStyle(text: text),
        ),
        strutStyle: AppText.h4.strut,
        textScaler: scaler,
        textDirection: direction,
      )..layout();
      final languageName = language?.nativeName;
      final label = TextPainter(
        text: TextSpan(
          text: languageName,
          style: languageName == null ? AppText.label.textStyle() : AppText.label.textStyle(text: languageName),
        ),
        textScaler: scaler,
        textDirection: direction,
      )..layout();
      final expandedWidth = (label.width + 40 + (onChangeLanguage == null ? 0 : 20)).clamp(
        48.0,
        constraints.maxWidth - 100,
      );
      final compact = hasTitle && heading.width > constraints.maxWidth - 2 * (expandedWidth + 32);
      final side = (compact ? 48.0 : expandedWidth) + 32;
      final width = (constraints.maxWidth - 2 * side).clamp(1.0, double.infinity);
      var copyWidth = text?.contains('\n') == true && heading.width > width ? heading.width : width;
      heading.maxLines = 2;
      heading.layout(maxWidth: copyWidth);
      // Copy without a manual break may wrap; shrink only if two lines still cannot fit.
      while (heading.didExceedMaxLines) {
        copyWidth *= 1.1;
        heading.layout(maxWidth: copyWidth);
      }
      final fit = (width / copyWidth).clamp(0.0, 1.0);
      final lineHeight = heading.computeLineMetrics().firstOrNull?.height ?? AppText.h4.lineHeight;
      final top = ((48 - lineHeight * fit) / 2).clamp(0.0, double.infinity);
      // Reserve two lines through capture, review and upload so the preview does not jump.
      final height = !hasTitle ? 48.0 : (24 + scaler.scale(AppText.h4.lineHeight) * 1.5).clamp(48.0, double.infinity);
      heading.dispose();
      label.dispose();
      return SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned(left: 12, top: 0, child: leading),
            if (text != null && text.isNotEmpty)
              Positioned(
                left: side,
                right: side,
                top: top,
                child: Semantics(
                  header: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: copyWidth,
                      child: FText(text, style: AppText.h4, align: TextAlign.center, maxLines: 2),
                    ),
                  ),
                ),
              ),
            if (language case final language?)
              Positioned(
                right: 24,
                top: 0,
                width: compact ? 48 : expandedWidth,
                child: ScriptLanguageChip(language: language, onTap: onChangeLanguage, compact: compact),
              ),
          ],
        ),
      );
    },
  );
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
