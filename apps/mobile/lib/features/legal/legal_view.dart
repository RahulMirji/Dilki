import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/legal/data/legal_models.dart';
import 'package:dilki_mobile/features/legal/legal_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/back_scope.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/checkbox.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// 68 Legal Viewer (`s68()` of `_gen/screens_h.py`), drawn from its inputs (see
/// `LegalViewerScreen` for the wiring).
///
/// Under the top bar the 3 px reading progress, then the scrolling document: banners, the
/// header (title, version line, language tabs, text size buttons) and the body. At the bottom
/// "Open in browser", or in the blocking variant the "I have read and agree" box and Accept &
/// Continue, follow the document in the same scroll view.
class LegalView extends StatelessWidget {
  const LegalView({
    super.key,
    required this.title,
    required this.blocking,
    required this.language,
    required this.large,
    required this.content,
    required this.progress,
    required this.scrollController,
    required this.onLanguage,
    required this.onTextSize,
    required this.onRetry,
    this.agreed = false,
    this.accepting = false,
    this.toast,
    this.onBack,
    this.onOpenInBrowser,
    this.onAgree,
    this.onAccept,
  });

  /// The top bar title: the document type's name, or "Updated Terms" when [blocking].
  final String? title;
  final bool blocking;

  /// The document language (an app language code), selected in the language tabs.
  final String language;
  final bool large;
  final LegalContent content;

  /// 0 to 1: the share of the document read.
  final double progress;
  final ScrollController scrollController;
  final ValueChanged<String> onLanguage;
  final ValueChanged<bool> onTextSize;
  final VoidCallback onRetry;
  final bool agreed;
  final bool accepting;
  final String? toast;
  final VoidCallback? onBack;

  /// Null when the config has no web page for the document: the link is not shown.
  final VoidCallback? onOpenInBrowser;

  /// Null while the agreement cannot be given (no document yet, or accepting).
  final ValueChanged<bool>? onAgree;

  /// Null while Accept & Continue is disabled.
  final VoidCallback? onAccept;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final toast = this.toast;
    final back = PageBackScope.maybeOf(context);
    final leading = blocking
        ? (back == null ? null : TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: back.onBack, semanticLabel: l.back))
        : TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back);
    final document = switch (content) {
      LegalReady(:final document) => document,
      _ => null,
    };
    final headerTitle = document?.title ?? title;
    final headerMeta = document == null || document.type == LegalTypes.terms
        ? null
        : l.legalVersionLine(document.version, document.effectiveDate);
    return DilkiBackground(
      // The viewer sets the document's size itself (the A buttons, which start from the
      // system text size), so the screen is drawn at the frames' size (68 Large-Text).
      child: MediaQuery.withNoTextScaling(
        child: NavigationScrollFrame(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _LegalTopHeader(
                leading: leading,
                title: headerTitle,
                meta: headerMeta,
                reserveMeta: content is LegalLoading,
              ),
              _ProgressLine(progress: progress),
            ],
          ),
          body: content is LegalFailed
              ? FailureStateRegion(
                  controller: scrollController,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [..._document(l), const SizedBox(height: 16), _bottom(l)],
                  ),
                )
              : NavigationScrollView(
                  controller: scrollController,
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _document(l)),
                      ),
                      const SizedBox(height: 16),
                      _bottom(l),
                      if (toast != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                          child: DilkiToast(message: toast, glyph: LucideGlyph.alertCircle),
                        ),
                    ],
                  ),
                ),
          controller: scrollController,
        ),
      ),
    );
  }

  List<Widget> _document(AppLocalizations l) {
    return [
      ...switch (content) {
        LegalLoading() => [
          _DocumentControls(
            language: language,
            large: large,
            onLanguage: onLanguage,
            onTextSize: onTextSize,
            accepting: accepting,
          ),
          for (var i = 0; i < 14; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            if (i % 4 == 3)
              const Align(alignment: Alignment.centerLeft, child: Skeleton(width: 220, height: 14))
            else
              const Skeleton(height: 14),
          ],
        ],
        LegalReady(:final document, :final saved) => [
          if (saved) ...[
            PersistentBanner(message: l.legalOfflineCached, variant: BannerVariant.offline),
            const SizedBox(height: 12),
          ],
          _DocumentControls(
            language: language,
            large: large,
            onLanguage: onLanguage,
            onTextSize: onTextSize,
            accepting: accepting,
          ),
          _DocumentBody(blocks: document.blocks, large: large),
        ],
        LegalFailed(:final offline, :final failure) => [
          FailureStateCard(
            title: l.legalLoadFailed,
            failure: failure ?? (offline ? const NetworkFailure() : null),
            onRetry: onRetry,
            retryLabel: l.legalTryAgain,
          ),
        ],
      },
    ];
  }

  Widget _bottom(AppLocalizations l) {
    final open = onOpenInBrowser;
    if (content is LegalFailed) {
      return ActionArea(
        children: [if (!blocking && open != null) LinkRow(label: l.legalOpenInBrowser, onTap: open)],
      );
    }
    if (blocking) return _AcceptPanel(agreed: agreed, accepting: accepting, onAgree: onAgree, onAccept: onAccept);
    if (open == null) return const SizedBox.shrink();
    return ActionArea(
      children: [LinkRow(label: l.legalOpenInBrowser, onTap: open)],
    );
  }
}

/// `scroll_progress()`: a 3 px Border line with the read share in Blue, whole px wide.
class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: 3,
        child: LayoutBuilder(
          builder: (context, c) => Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: AppColors.border)),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: (c.maxWidth * progress.clamp(0.0, 1.0)).roundToDouble(),
                child: const ColoredBox(color: AppColors.blue),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Top header with the optional Back button on the left and the H2 document title + version
/// metadata right beside it above the reading progress line.
class _LegalTopHeader extends StatelessWidget {
  const _LegalTopHeader({required this.leading, required this.title, required this.meta, required this.reserveMeta});

  final Widget? leading;
  final String? title;
  final String? meta;
  final bool reserveMeta;

  @override
  Widget build(BuildContext context) {
    final leading = this.leading;
    final title = this.title;
    final meta = this.meta;
    final sidePadding = leading != null ? 64.0 : 24.0;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: DilkiTopBar.height),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(sidePadding, 11, sidePadding, 10),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (title != null)
                    Semantics(
                      header: true,
                      child: FText(title, style: AppText.h2, color: AppColors.navy, align: TextAlign.center),
                    ),
                  if (meta != null) ...[
                    const SizedBox(height: 2),
                    FText(meta, style: AppText.caption, align: TextAlign.center),
                  ] else if (reserveMeta)
                    const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          if (leading != null) Positioned(left: 12, top: 4, child: leading),
        ],
      ),
    );
  }
}

/// Language switcher tabs and text size toggle directly below the reading progress line.
class _DocumentControls extends StatelessWidget {
  const _DocumentControls({
    required this.language,
    required this.large,
    required this.onLanguage,
    required this.onTextSize,
    required this.accepting,
  });

  final String language;
  final bool large;
  final ValueChanged<String> onLanguage;
  final ValueChanged<bool> onTextSize;
  final bool accepting;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 48,
          child: Row(
            children: [
              IgnorePointer(
                ignoring: accepting,
                child: Semantics(
                  enabled: !accepting,
                  child: _LanguageTabs(selected: language, onSelect: onLanguage),
                ),
              ),
              const Spacer(),
              _TextSizeButtons(large: large, onChanged: onTextSize),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// `seg_tabs(..., w=160, h=40)`: a White 50% frosted track (radius 20, no shadow); the active
/// segment is White with the `sh-sm` shadow, 4 px inside the track, with a Blue 14/600 label
/// (Slate when inactive) on the baseline 25. Each language is named in itself. The tabs are
/// English and the app language (Hindi while the app is in English), two as the frames draw.
class _LanguageTabs extends StatelessWidget {
  const _LanguageTabs({required this.selected, required this.onSelect});

  final String selected;
  final ValueChanged<String> onSelect;

  static const _width = 160.0;

  @override
  Widget build(BuildContext context) {
    final app = Localizations.localeOf(context).languageCode;
    final locales = [const Locale('en'), Locale(app == 'en' ? 'hi' : app)];
    final segment = (_width - 8) / locales.length;
    return SizedBox(
      width: _width,
      height: 48,
      child: Stack(
        children: [
          const Positioned(
            left: 0,
            top: 4,
            width: _width,
            height: 40,
            child: Glass(radius: 20, shadow: false, opacity: 0.5),
          ),
          for (final (i, locale) in locales.indexed)
            Positioned(
              left: 4 + i * segment,
              top: 0,
              width: segment,
              height: 48,
              child: _LanguageSegment(
                label: lookupAppLocalizations(locale).languageNativeName,
                active: locale.languageCode == selected,
                onTap: () => onSelect(locale.languageCode),
              ),
            ),
        ],
      ),
    );
  }
}

class _LanguageSegment extends StatelessWidget {
  const _LanguageSegment({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          children: [
            if (active)
              const Positioned(
                left: 0,
                right: 0,
                top: 8,
                height: 32,
                child: CustomPaint(painter: _ActiveSegmentPainter()),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: 4,
              child: BaselineBox(
                baseline: 25,
                style: AppText.label,
                child: FText(
                  label,
                  style: AppText.label,
                  color: active ? AppColors.blue : AppColors.slate,
                  align: TextAlign.center,
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveSegmentPainter extends CustomPainter {
  const _ActiveSegmentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = svgRRect(Offset.zero & size, size.height / 2);
    paintSvgShadow(canvas, rrect, AppShadows.small);
    canvas.drawRRect(rrect, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_ActiveSegmentPainter oldDelegate) => false;
}

/// The text size buttons: an 80 x 40 White box (radius 12, 1 px Card Border) with a 13/700 and
/// an 18/700 "A" centered 20 and 56 px from its left. Large: the big A is Blue and the small
/// one Tertiary; standard: both Navy. Each half is a 48 x 48 target (they reach 16 px left of
/// the box).
class _TextSizeButtons extends StatelessWidget {
  const _TextSizeButtons({required this.large, required this.onChanged});

  final bool large;
  final ValueChanged<bool> onChanged;

  static final _small = AppText.notice.copyWith(weight: FontWeight.w700);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      width: 96,
      height: 48,
      child: Stack(
        children: [
          const Positioned(left: 16, top: 4, width: 80, height: 40, child: CustomPaint(painter: _SizeBoxPainter())),
          Positioned(
            left: 0,
            top: 0,
            width: 48,
            height: 48,
            child: _SizeButton(
              symbol: l.legalTextSizeSymbol,
              semanticLabel: l.legalTextSmaller,
              selected: !large,
              style: _small,
              color: large ? AppColors.tertiary : AppColors.navy,
              centerX: 36,
              baseline: 29,
              onTap: () => onChanged(false),
            ),
          ),
          Positioned(
            left: 48,
            top: 0,
            width: 48,
            height: 48,
            child: _SizeButton(
              symbol: l.legalTextSizeSymbol,
              semanticLabel: l.legalTextLarger,
              selected: large,
              style: AppText.h4,
              color: large ? AppColors.blue : AppColors.navy,
              centerX: 24,
              baseline: 30,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _SizeButton extends StatelessWidget {
  const _SizeButton({
    required this.symbol,
    required this.semanticLabel,
    required this.selected,
    required this.style,
    required this.color,
    required this.centerX,
    required this.baseline,
    required this.onTap,
  });

  final String symbol;
  final String semanticLabel;
  final bool selected;
  final FStyle style;
  final Color color;

  /// Center of the letter and its baseline, in this 48 x 48 target.
  final double centerX;
  final double baseline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              left: centerX - 24,
              width: 48,
              top: 0,
              child: BaselineBox(
                baseline: baseline,
                style: style,
                child: FText(symbol, style: style, color: color, align: TextAlign.center, maxLines: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SizeBoxPainter extends CustomPainter {
  const _SizeBoxPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = svgRRect(Offset.zero & size, 12);
    canvas.drawRRect(rrect, Paint()..color = AppColors.white);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.cardBorder,
    );
  }

  @override
  bool shouldRepaint(_SizeBoxPainter oldDelegate) => false;
}

/// `legal_body()`: headings 17/700/26 Navy and Body paragraphs (15/22 Slate), 4 px under a
/// heading and 20 px before the next one; Large-Text 19/700/30 and 17/26. Paragraphs and
/// lists that follow each other are 16 px apart, list items 8 px.
class _DocumentBody extends StatelessWidget {
  const _DocumentBody({required this.blocks, required this.large});

  final List<LegalBlock> blocks;
  final bool large;

  static final _heading = AppText.h4.copyWith(size: 17);
  static final _headingLarge = AppText.h4.copyWith(size: 19, lineHeight: 30);

  static double _gap(LegalBlock previous, LegalBlock next) => next is LegalHeading
      ? 20
      : previous is LegalHeading
      ? 4
      : 16;

  @override
  Widget build(BuildContext context) {
    final heading = large ? _headingLarge : _heading;
    final body = large ? AppText.bodyLarge : AppText.body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) SizedBox(height: _gap(blocks[i - 1], block)),
          switch (block) {
            LegalHeading(:final text) => Semantics(header: true, child: FText(text, style: heading)),
            LegalParagraph(:final text) => FText(text, style: body),
            LegalList(:final items) => _Bullets(items: items, style: body),
          },
        ],
      ],
    );
  }
}

class _Bullets extends StatelessWidget {
  const _Bullets({required this.items, required this.style});

  final List<String> items;
  final FStyle style;

  @override
  Widget build(BuildContext context) {
    final dot = style.size / 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, item) in items.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 16,
                height: style.lineHeight,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: dot,
                    height: dot,
                    decoration: BoxDecoration(color: style.color, shape: BoxShape.circle),
                  ),
                ),
              ),
              Expanded(child: FText(item, style: style)),
            ],
          ),
        ],
      ],
    );
  }
}

/// The blocking variant's bottom panel (from 88 px above the button, on the app background): the 24 px
/// checkbox at x 28 with its 48 px target, the Navy Body label from x 64 (290 wide, 10 px under
/// the target's top), then Accept & Continue 22 px under the label.
class _AcceptPanel extends StatelessWidget {
  const _AcceptPanel({required this.agreed, required this.accepting, required this.onAgree, required this.onAccept});

  final bool agreed;
  final bool accepting;
  final ValueChanged<bool>? onAgree;
  final VoidCallback? onAccept;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final onAgree = this.onAgree;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + ActionArea.bottomGap),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          MergeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAgree == null ? null : () => onAgree(!agreed),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(width: 16),
                  DilkiCheckbox(checked: agreed, onChanged: onAgree),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10, right: 36),
                      child: FText(l.legalAgreeUpdated, style: AppText.body, color: AppColors.navy),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: DilkiButton(label: l.legalAcceptContinue, onPressed: onAccept, loading: accepting),
          ),
        ],
      ),
    );
  }
}
