import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/features/onboarding/gender/top_notice.dart';
import 'package:dilki_mobile/features/onboarding/role/data/role_api.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/art_assets.g.dart';
import 'package:dilki_mobile/shared/art/art_image.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/onboarding_form.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/option_card.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// 05 Role Select, drawn from its inputs (see `RoleScreen` for the wiring).
class RoleView extends StatelessWidget {
  const RoleView({
    super.key,
    this.failure,
    required this.selected,
    required this.failed,
    required this.button,
    required this.onBack,
    required this.onSelect,
    required this.onContinue,
  });

  final IntendedRole? selected;

  /// The last save failed (the error banner under the top bar).
  final bool failed;
  final AppFailure? failure;
  final ButtonUi button;
  final VoidCallback onBack;
  final ValueChanged<IntendedRole> onSelect;
  final VoidCallback onContinue;

  OptionCardState _state(IntendedRole r) => selected == r ? OptionCardState.selected : OptionCardState.unselected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return OnboardingForm(
      topBar: DilkiTopBar(
        leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
        center: StepProgress(step: 4, total: 7, semanticLabel: l.stepOf(4, 7)),
      ),
      action: DilkiButton(
        label: l.roleContinue,
        onPressed: button == ButtonUi.disabled ? null : onContinue,
        loading: button == ButtonUi.loading,
        iconRight: button == ButtonUi.enabled ? LucideGlyph.arrowRight : null,
      ),
      children: [
        if (failed) ...[
          const SizedBox(height: 4),
          TopNoticeBanner(TopNotice.error, failure: failure),
        ] else
          const SizedBox(height: 8),
        const HeroArt(ArtAssets.heroGirlClean, height: 164),
        const SizedBox(height: 12),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 310),
            child: FText(l.roleTitle, style: AppText.h1, align: TextAlign.center),
          ),
        ),
        const SizedBox(height: 8),
        FText(l.roleDescription, style: AppText.body, align: TextAlign.center),
        const SizedBox(height: 20),
        OptionCard(
          title: l.roleHost,
          description: l.roleHostDescription,
          height: 84,
          leading: OptionIconCircle(
            LucideGlyph.crown,
            background: AppColors.coralTint,
            color: AppColors.coral,
            selected: selected == IntendedRole.host,
          ),
          state: _state(IntendedRole.host),
          onTap: () => onSelect(IntendedRole.host),
        ),
        const SizedBox(height: 12),
        OptionCard(
          title: l.roleUser,
          description: l.roleUserDescription,
          height: 84,
          leading: OptionIconCircle(LucideGlyph.users, selected: selected == IntendedRole.user),
          state: _state(IntendedRole.user),
          onTap: () => onSelect(IntendedRole.user),
        ),
      ],
    );
  }
}
