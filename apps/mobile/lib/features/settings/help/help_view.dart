import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/features/settings/help/data/help_repository.dart';
import 'package:dilki_mobile/features/settings/help/help_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/icon_box.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// 65 Help Center (`s65()` in the design generator), drawn from one state: the search field,
/// the topic grid and top questions (home), one category's questions, search results, the empty
/// search, the saved-copy banner, the loading and error states, and Contact Support at the bottom.
class HelpView extends StatelessWidget {
  const HelpView({
    super.key,
    required this.state,
    required this.searchController,
    required this.searchFocus,
    required this.toast,
    required this.onBack,
    required this.onSearch,
    required this.onCategory,
    required this.onToggle,
    required this.onFeedback,
    required this.onRetry,
    required this.onContact,
  });

  final HelpState state;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final String? toast;
  final VoidCallback onBack;
  final ValueChanged<String> onSearch;
  final ValueChanged<HelpCategory> onCategory;
  final ValueChanged<String> onToggle;
  final void Function(String articleId, bool helpful) onFeedback;
  final VoidCallback onRetry;

  /// Null hides Contact Support (no support link in the config).
  final VoidCallback? onContact;

  static const _contentTop = 103.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final searchInput = DilkiTextInput(
      controller: searchController,
      focusNode: searchFocus,
      hint: l.helpSearchHint,
      semanticLabel: l.helpSearchHint,
      leadingGlyph: LucideGlyph.search,
      textInputAction: TextInputAction.search,
      onChanged: onSearch,
      onSubmitted: onSearch,
    );

    final body = state.body;
    final toast = this.toast;
    final contact = onContact;
    final buttonTop = insets.bottom + ActionArea.bottomGap + 56;
    return DilkiBackground(
      child: Stack(
        children: [
          Positioned.fill(
            top: _contentTop,
            // The content runs on behind Contact Support to the bottom edge; scrolled to its end
            // it stops 24 px + 16 px above the button.
            child: ClipRect(
              child: body is HelpFailed
                  ? Column(
                      children: [
                        Padding(padding: const EdgeInsets.fromLTRB(24, 12, 24, 0), child: searchInput),
                        Expanded(
                          child: FailureStateRegion(
                            padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + insets.bottom),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ..._content(l, body),
                                if (contact != null) ...[
                                  const SizedBox(height: 12),
                                  DilkiButton(
                                    label: l.helpContact,
                                    kind: DilkiButtonKind.secondary,
                                    onPressed: contact,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      // The frames start the content at 115 (12 under the top bar).
                      padding: EdgeInsets.fromLTRB(
                        24,
                        115 - _contentTop,
                        24,
                        24 + insets.bottom + MediaQuery.viewInsetsOf(context).bottom,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (body is HelpLoaded && body.cached) ...[
                            PersistentBanner(message: l.helpOfflineCached, variant: BannerVariant.offline),
                            const SizedBox(height: 12),
                          ],
                          searchInput,
                          const SizedBox(height: 24),
                          ..._content(l, body),
                          if (contact != null)
                            ActionArea(
                              inline: true,
                              children: [
                                DilkiButton(label: l.helpContact, kind: DilkiButtonKind.secondary, onPressed: contact),
                              ],
                            ),
                        ],
                      ),
                    ),
            ),
          ),
          if (toast != null)
            Positioned(
              left: 24,
              right: 24,
              // `toast(666)`: its bottom (714) is 24 px above the button (738).
              bottom: buttonTop + 24,
              child: DilkiToast(message: toast),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: insets.top,
            child: DilkiTopBar(
              title: l.helpTitle,
              leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(AppLocalizations l, HelpBody body) {
    switch (body) {
      case HelpLoading():
        return [Semantics(label: l.helpLoading, child: const _LoadingRows())];
      case HelpFailed(:final failure):
        return [
          FailureStateCard(
            title: l.helpErrorTitle,
            failure: failure,
            onRetry: onRetry,
            retryLabel: l.helpRetry,
            onBack: onBack,
          ),
        ];
      case HelpLoaded(:final page):
        return switch (state.query) {
          HelpHome() => _home(l, page),
          HelpInCategory(:final category) => [
            SizedBox(
              height: 38,
              child: Semantics(header: true, child: LineText(category.title, style: AppText.h4, baseline: 19)),
            ),
            ..._articles(page.articles),
            if (page.articles.isEmpty) _noResults(l),
          ],
          HelpSearch(:final text) =>
            page.articles.isEmpty
                ? [_noResults(l)]
                : [
                    SizedBox(
                      height: 32,
                      child: Semantics(
                        liveRegion: true,
                        child: LineText(
                          l.helpResults(page.articles.length, text),
                          style: AppText.label,
                          baseline: 15,
                          color: AppColors.slate,
                        ),
                      ),
                    ),
                    ..._articles(page.articles),
                  ],
        };
    }
  }

  Widget _noResults(AppLocalizations l) => Padding(
    padding: const EdgeInsets.only(top: 140 - 40),
    child: Semantics(
      liveRegion: true,
      child: EmptyState(glyph: LucideGlyph.search, title: l.helpNoResultsTitle, body: l.helpNoResultsBody),
    ),
  );

  List<Widget> _home(AppLocalizations l, HelpPage page) => [
    if (page.categories.isNotEmpty) ...[
      _SectionLabel(l.helpBrowse),
      _TopicGrid(categories: page.categories, onTap: onCategory),
      // `y += 300 + 12`: three 100 px rows (the last one's 12 px gap included), then 12.
      const SizedBox(height: 12 + 12),
    ],
    if (page.articles.isNotEmpty) ...[_SectionLabel(l.helpTopQuestions), ..._articles(page.articles)],
  ];

  List<Widget> _articles(List<HelpArticle> articles) => [
    for (final a in articles)
      _Accordion(
        article: a,
        open: state.openArticle == a.id,
        helpful: state.feedback[a.id],
        onToggle: () => onToggle(a.id),
        onFeedback: (v) => onFeedback(a.id, v),
      ),
  ];
}

/// `section_label()`: 14/600 Slate on the baseline 15 of a 28 px slot.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 28,
    child: Semantics(
      header: true,
      child: LineText(text, style: AppText.label, baseline: 15, color: AppColors.slate),
    ),
  );
}

/// Topic cards: two columns of 165 x 88 frosted cards 12 px apart, rows 100 apart; a 32 px icon
/// box at 16 and the 13/600 title (17 px lines, wrapped at 140) from 54.
class _TopicGrid extends StatelessWidget {
  const _TopicGrid({required this.categories, required this.onTap});

  final List<HelpCategory> categories;
  final ValueChanged<HelpCategory> onTap;

  static const _title = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 17);

  static LucideGlyph glyphOf(HelpIcon icon) => switch (icon) {
    HelpIcon.user => LucideGlyph.user,
    HelpIcon.phone => LucideGlyph.phone,
    HelpIcon.wallet => LucideGlyph.wallet,
    HelpIcon.badgeCheck => LucideGlyph.badgeCheck,
    HelpIcon.shieldCheck => LucideGlyph.shieldCheck,
    HelpIcon.messageCircle => LucideGlyph.messageCircle,
    HelpIcon.help => LucideGlyph.circleHelp,
  };

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < categories.length; i += 2) {
      Widget card(HelpCategory c) => Expanded(
        child: Tap(
          label: c.title,
          onTap: () => onTap(c),
          child: Glass(
            radius: 20,
            shadow: false,
            child: SizedBox(
              height: 88,
              child: Padding(
                padding: const EdgeInsets.only(left: 16, top: 16, right: 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBox(glyphOf(c.icon), size: 32, iconSize: 18, radius: 10),
                    const SizedBox(height: 54 - 16 - 32),
                    FText(c.title, style: _title, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
          child: Row(
            children: [
              card(categories[i]),
              const SizedBox(width: 12),
              if (i + 1 < categories.length) card(categories[i + 1]) else const Expanded(child: SizedBox()),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

/// `accordion()`: the question (15/500, wrapped at 290) centered in a row of at least 56, the
/// chevron at x 346; open, the Body answer, then "Was this helpful?" with Yes / No chips (32
/// high) 12 px under it; a 1 px divider at the bottom.
class _Accordion extends StatelessWidget {
  const _Accordion({
    required this.article,
    required this.open,
    required this.helpful,
    required this.onToggle,
    required this.onFeedback,
  });

  final HelpArticle article;
  final bool open;
  final bool? helpful;
  final VoidCallback onToggle;
  final ValueChanged<bool> onFeedback;

  static const _ask = FStyle(size: 13, weight: FontWeight.w400, lineHeight: 19, color: AppColors.slate);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final helpful = this.helpful;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: open,
          label: article.question,
          excludeSemantics: true,
          onTap: onToggle,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    // The question wraps 52 px short of the row's end (290 of 342 in the frame).
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 32),
                        child: FText(article.question, style: AppText.bodyMedium),
                      ),
                    ),
                    LucideIcon(
                      open ? LucideGlyph.chevronUp : LucideGlyph.chevronDown,
                      size: 20,
                      color: AppColors.slate,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (open) ...[
          // The generator wraps at 342 px with estimated widths; the real glyphs of its lines need up to
          // 343.4 px, so the answer may use 2 px of the right margin to break where the frames do.
          _WiderBy(extra: 2, child: FText(article.answer, style: AppText.body)),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: Stack(
              children: [
                Positioned(left: 0, top: 0, child: LineText(l.helpWasHelpful, style: _ask, baseline: 22)),
                Positioned(
                  left: 160 - 24,
                  // DilkiChip pads its 32 px pill to the 40 px touch row plus [DilkiChip.touchPadding].
                  top: 4 - DilkiChip.touchPadding - (DilkiChip.height - 32) / 2,
                  child: Row(
                    children: [
                      DilkiChip(
                        label: l.helpYes,
                        chipHeight: 32,
                        state: helpful == true ? DilkiChipState.selected : DilkiChipState.unselected,
                        onTap: () => onFeedback(true),
                      ),
                      const SizedBox(width: 8),
                      DilkiChip(
                        label: l.helpNo,
                        chipHeight: 32,
                        state: helpful == false ? DilkiChipState.selected : DilkiChipState.unselected,
                        onTap: () => onFeedback(false),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 1, child: ColoredBox(color: AppColors.cardBorder)),
      ],
    );
  }
}

class _LoadingRows extends StatelessWidget {
  const _LoadingRows();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Skeleton(width: 120, height: 14),
      SizedBox(height: 14),
      Row(
        children: [
          Expanded(child: Skeleton(height: 88, radius: 20)),
          SizedBox(width: 12),
          Expanded(child: Skeleton(height: 88, radius: 20)),
        ],
      ),
      SizedBox(height: 12),
      Row(
        children: [
          Expanded(child: Skeleton(height: 88, radius: 20)),
          SizedBox(width: 12),
          Expanded(child: Skeleton(height: 88, radius: 20)),
        ],
      ),
      SizedBox(height: 24),
      Skeleton(height: 20),
      SizedBox(height: 36),
      Skeleton(height: 20),
    ],
  );
}

/// Lays out [child] at its own width but reports the parent's width (the extra spills right,
/// unclipped), so a text block can use [extra] px of the margin.
class _WiderBy extends SingleChildRenderObjectWidget {
  const _WiderBy({required this.extra, required super.child});

  final double extra;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWiderBy(extra);

  @override
  void updateRenderObject(BuildContext context, _RenderWiderBy renderObject) => renderObject.extra = extra;
}

class _RenderWiderBy extends RenderProxyBox {
  _RenderWiderBy(this._extra);

  double _extra;

  set extra(double value) {
    if (value == _extra) return;
    _extra = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final c = constraints;
    child!.layout(c.copyWith(maxWidth: c.maxWidth + _extra), parentUsesSize: true);
    size = c.constrain(Size(c.maxWidth, child!.size.height));
  }
}
