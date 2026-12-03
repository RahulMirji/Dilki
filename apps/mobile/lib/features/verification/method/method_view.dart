import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/onboarding/gender/top_notice.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/art_assets.g.dart';
import 'package:dilki_mobile/shared/art/art_image.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/onboarding_form.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/option_card.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// 07 Verification Method, drawn from its inputs (`s07_body()` in `_gen/screens_c.py`).
class MethodView extends StatelessWidget {
  const MethodView({
    super.key,
    required this.loading,
    required this.selected,
    required this.notice,
    required this.canProceed,
    required this.onBack,
    required this.onSelect,
    required this.onProceed,
    this.loadFailed = false,
    this.failure,
    this.onRetry,
    this.online,
  });

  /// Checking for an existing application: the method card is a skeleton.
  final bool loading;
  final bool selected;
  final TopNotice? notice;
  final bool canProceed;
  final VoidCallback onBack;
  final VoidCallback onSelect;
  final VoidCallback onProceed;
  final bool loadFailed;
  final AppFailure? failure;
  final VoidCallback? onRetry;
  final bool? online;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (loadFailed) {
      return DilkiBackground(
        child: SafeArea(
          child: Column(
            children: [
              DilkiTopBar(
                leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
                center: StepProgress(step: 6, total: 7, semanticLabel: l.stepOf(6, 7)),
              ),
              Expanded(
                child: FailureStateRegion(
                  child: FailureStateCard(
                    title: l.verifyMethodTitle,
                    failure: failure,
                    online: online,
                    onRetry: onRetry,
                    onBack: onBack,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return OnboardingForm(
      topBar: DilkiTopBar(
        leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
        center: StepProgress(step: 6, total: 7, semanticLabel: l.stepOf(6, 7)),
      ),
      action: loadFailed
          ? const SizedBox.shrink()
          : DilkiButton(
              label: l.verifyMethodProceed,
              onPressed: canProceed ? onProceed : null,
              iconRight: canProceed ? LucideGlyph.arrowRight : null,
            ),
      children: [
        if (loadFailed) ...[
          const SizedBox(height: 24),
          FailureStateCard(title: l.verifyMethodTitle, failure: failure, online: online, onRetry: onRetry),
        ] else ...[
          if (notice != null) ...[const SizedBox(height: 4), TopNoticeBanner(notice!)] else const SizedBox(height: 8),
          const HeroArt(ArtAssets.heroVerify, height: 168),
          const SizedBox(height: 8),
          _Centered(FText(l.verifyMethodTitle, style: AppText.h2, align: TextAlign.center)),
          const SizedBox(height: 8),
          _Centered(FText(l.verifyMethodDescription, style: AppText.body, align: TextAlign.center)),
          const SizedBox(height: 20),
          if (loading)
            const _CardSkeleton()
          else
            // The frame keeps the card at 96 while its three description lines need 98; at 1x the
            // card keeps the drawn height, larger text lets it grow.
            _FrameHeight(
              height: 96,
              child: OptionCard(
                title: l.verifyMethodVideoTitle,
                description: l.verifyMethodVideoDescription,
                leading: OptionIconCircle(LucideGlyph.video, selected: selected),
                state: selected ? OptionCardState.selected : OptionCardState.unselected,
                height: 96,
                onTap: onSelect,
              ),
            ),
          const SizedBox(height: 12),
          const _PrivacyCard(),
        ],
      ],
    );
  }
}

class _FrameHeight extends StatelessWidget {
  const _FrameHeight({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) > 1) return child;
    return SizedBox(
      height: height,
      child: OverflowBox(alignment: Alignment.topCenter, maxHeight: double.infinity, child: child),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 300), child: child),
  );
}

/// The method card while loading: White card, a 56 px skeleton circle and three lines.
class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: 96,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder, width: 1.5),
          ),
          child: const Stack(
            children: [
              Positioned(left: 16, top: 20, child: Skeleton(width: 56, height: 56, radius: 28)),
              Positioned(left: 88, top: 26, child: Skeleton(width: 150, height: 16)),
              Positioned(left: 88, top: 52, child: Skeleton(width: 200, height: 12)),
              Positioned(left: 88, top: 70, child: Skeleton(width: 160, height: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  static final _titleStyle = AppText.bodyMedium.copyWith(weight: FontWeight.w700);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 76),
        clipBehavior: Clip.none,
        decoration: BoxDecoration(
          color: AppColors.coralTint.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.coralTint, width: 1.5),
        ),
        child: Stack(
          children: [
            // Positions are from the frame's card edge; the 1.5 px border insets the child.
            Positioned(
              left: 16.5,
              top: 14.5,
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.coralTint, shape: BoxShape.circle),
                child: const LucideIcon(LucideGlyph.shield, color: AppColors.coral),
              ),
            ),
            Positioned(
              left: 78.5,
              right: 16.5,
              top: 28.5 - _titleStyle.baselineInLine,
              child: FText(
                l.verifyMethodPrivacyTitle,
                style: _titleStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Padding(
              // 236 wide on the 342 card.
              padding: const EdgeInsets.only(left: 78.5, right: 24.5, top: 34.5, bottom: 6.5),
              child: FText(l.verifyMethodPrivacyBody, style: AppText.notice),
            ),
          ],
        ),
      ),
    );
  }
}
