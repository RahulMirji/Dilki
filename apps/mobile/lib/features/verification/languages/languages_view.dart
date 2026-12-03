import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/onboarding/gender/top_notice.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/onboarding_form.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// What the list area of 09A shows.
sealed class LanguagesBody {
  const LanguagesBody();
}

final class LanguagesBodyLoading extends LanguagesBody {
  const LanguagesBodyLoading();
}

final class LanguagesBodyFailed extends LanguagesBody {
  const LanguagesBodyFailed({this.failure});
  final AppFailure? failure;
}

final class LanguagesBodyList extends LanguagesBody {
  const LanguagesBodyList({required this.visible, required this.selected, required this.max});
  final List<HostLanguage> visible;
  final List<String> selected;
  final int max;
  bool get atLimit => selected.length >= max;
}

/// 09A Host Languages, drawn from its inputs (`s09a_body()` / `s09a_sheet_body()` in
/// `_gen/screens_c.py`). [asSheet]: opened from 24 / 26 over the scrim, Save instead of Continue.
class LanguagesView extends StatelessWidget {
  const LanguagesView({
    super.key,
    required this.asSheet,
    required this.body,
    required this.notice,
    required this.buttonEnabled,
    required this.saving,
    required this.search,
    required this.searchFocus,
    required this.onSearch,
    required this.onToggle,
    required this.onRetry,
    required this.onBack,
    required this.onSave,
    this.failure,
    this.online,
  });

  final bool asSheet;
  final LanguagesBody body;
  final TopNotice? notice;
  final bool buttonEnabled;
  final bool saving;
  final TextEditingController search;
  final FocusNode searchFocus;
  final ValueChanged<String> onSearch;
  final ValueChanged<String> onToggle;
  final VoidCallback onRetry;
  final VoidCallback onBack;
  final VoidCallback onSave;
  final AppFailure? failure;
  final bool? online;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (body case LanguagesBodyFailed(:final failure)) {
      final recovery = FailureStateRegion(
        child: FailureStateCard(
          title: l.verifyLanguagesTitle,
          failure: failure,
          online: online,
          onRetry: onRetry,
          retryLabel: l.verifyLanguagesRetry,
          onBack: onBack,
        ),
      );
      if (asSheet) {
        return DilkiBackground(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: AppColors.scrim),
              Positioned(
                left: 0,
                right: 0,
                top: MediaQuery.paddingOf(context).top + 12,
                bottom: 0,
                child: DilkiSheet(child: recovery),
              ),
            ],
          ),
        );
      }
      return DilkiBackground(
        child: SafeArea(
          child: Column(
            children: [
              DilkiTopBar(
                leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
                center: StepProgress(step: 7, total: 7, semanticLabel: l.stepOf(7, 7)),
              ),
              Expanded(child: recovery),
            ],
          ),
        ),
      );
    }

    final button = DilkiButton(
      label: asSheet ? l.verifyLanguagesSave : l.verifyLanguagesContinue,
      onPressed: buttonEnabled && !saving ? onSave : null,
      loading: saving,
      iconRight: buttonEnabled && !saving && !asSheet ? LucideGlyph.arrowRight : null,
    );
    if (!asSheet) {
      return OnboardingForm(
        topBar: DilkiTopBar(
          leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
          center: StepProgress(step: 7, total: 7, semanticLabel: l.stepOf(7, 7)),
        ),
        action: button,
        children: [
          if (notice != null) ...[
            const SizedBox(height: 4),
            TopNoticeBanner(notice!, failure: failure),
            const SizedBox(height: 16),
          ] else
            const SizedBox(height: 8),
          ..._content(l),
        ],
      );
    }
    final top = MediaQuery.paddingOf(context).top + 12;
    // Over 24 / 26 the frame draws the app background under the scrim (`s09a_sheet_body`).
    return DilkiBackground(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: AppColors.scrim),
          Positioned(
            left: 0,
            right: 0,
            top: top,
            bottom: 0,
            child: DilkiSheet(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  24,
                  24,
                  24,
                  24 + MediaQuery.paddingOf(context).bottom + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (notice != null) ...[TopNoticeBanner(notice!, failure: failure), const SizedBox(height: 16)],
                    ..._content(l),
                    ActionArea(inline: true, children: [button]),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(AppLocalizations l) {
    final b = body;
    final max = b is LanguagesBodyList ? b.max : null;
    return [
      FText(l.verifyLanguagesTitle, style: AppText.h2),
      const SizedBox(height: 8),
      // The limit comes with the list; until then the description waits for it.
      FText(max == null ? '' : l.verifyLanguagesDescription(max), style: AppText.body),
      const SizedBox(height: 24),
      DilkiTextInput(
        controller: search,
        focusNode: searchFocus,
        hint: l.verifyLanguagesSearch,
        semanticLabel: l.verifyLanguagesSearch,
        leadingGlyph: LucideGlyph.search,
        look: b is LanguagesBodyList ? DilkiInputLook.normal : DilkiInputLook.disabled,
        onChanged: onSearch,
        textInputAction: TextInputAction.search,
      ),
      const SizedBox(height: 16),
      _Counter(
        text: switch (b) {
          LanguagesBodyList(:final selected, :final max, :final atLimit) =>
            atLimit ? l.verifyLanguagesCountLimit(selected.length, max) : l.verifyLanguagesCount(selected.length, max),
          _ => '',
        },
      ),
      const SizedBox(height: 12),
      switch (b) {
        LanguagesBodyLoading() => const _ChipSkeletons(),
        LanguagesBodyFailed(:final failure) => FailureStateCard(
          title: l.verifyLanguagesTitle,
          failure: failure,
          online: online,
          onRetry: onRetry,
          retryLabel: l.verifyLanguagesRetry,
        ),
        LanguagesBodyList(visible: final v) when v.isEmpty => _NoResult(l),
        LanguagesBodyList(:final visible, :final selected, :final atLimit) => Transform.translate(
          offset: const Offset(0, -DilkiChip.touchPadding),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final lang in visible)
                DilkiChip(
                  label: lang.name,
                  state: selected.contains(lang.code)
                      ? DilkiChipState.selected
                      : atLimit
                      ? DilkiChipState.disabled
                      : DilkiChipState.unselected,
                  onTap: () => onToggle(lang.code),
                ),
            ],
          ),
        ),
      },
    ];
  }
}

/// "3 of 8 selected": 13/400 Slate on the baseline 14 of a 19 px line.
class _Counter extends StatelessWidget {
  const _Counter({required this.text});
  final String text;

  static final _style = AppText.notice.copyWith(weight: FontWeight.w400);

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    // The row is 19 high with the baseline at 14 (`t1(24, y + 14, ...)`); larger text grows it.
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 19),
      child: Transform.translate(
        offset: Offset(0, 14 - _style.baselineInLine),
        child: FText(text, style: _style),
      ),
    ),
  );
}

class _ChipSkeletons extends StatelessWidget {
  const _ChipSkeletons();

  static const _widths = <double>[72, 88, 96, 64, 84, 100, 76, 92, 70, 86];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Wrap(
      spacing: 8,
      runSpacing: 12,
      children: [for (final w in _widths) Skeleton(width: w, height: 40, radius: 20)],
    ),
  );
}

class _NoResult extends StatelessWidget {
  const _NoResult(this.l);
  final AppLocalizations l;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 16),
      Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
        child: const LucideIcon(LucideGlyph.search, size: 32, color: AppColors.blue),
      ),
      const SizedBox(height: 16),
      FText(l.verifyLanguagesNoResultTitle, style: AppText.bodyMedium, align: TextAlign.center),
      const SizedBox(height: 2),
      FText(l.verifyLanguagesNoResultBody, style: AppText.body, align: TextAlign.center),
    ],
  );
}
