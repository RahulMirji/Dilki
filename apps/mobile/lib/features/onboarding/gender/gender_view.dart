import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/features/onboarding/gender/data/gender_api.dart';
import 'package:dilki_mobile/features/onboarding/gender/top_notice.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/art_assets.g.dart';
import 'package:dilki_mobile/shared/art/art_image.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/onboarding_form.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/option_card.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// 04 Gender, drawn from its inputs (see `GenderScreen` for the wiring). No back button: the
/// phone is verified and there is nothing to go back to.
class GenderView extends StatelessWidget {
  const GenderView({
    super.key,
    required this.selected,
    required this.locked,
    required this.notice,
    required this.button,
    required this.onSelect,
    required this.onContinue,
  });

  final Gender? selected;

  /// The gender is saved: [selected] is shown selected, the other card disabled.
  final bool locked;
  final TopNotice? notice;
  final ButtonUi button;
  final ValueChanged<Gender> onSelect;
  final VoidCallback onContinue;

  OptionCardState _state(Gender g) {
    if (selected == g) return OptionCardState.selected;
    return locked ? OptionCardState.disabled : OptionCardState.unselected;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return OnboardingForm(
      topBar: DilkiTopBar(center: StepProgress(step: 3, total: 7, semanticLabel: l.stepOf(3, 7))),
      action: DilkiButton(
        label: l.genderContinue,
        onPressed: button == ButtonUi.disabled ? null : onContinue,
        loading: button == ButtonUi.loading,
        iconRight: button == ButtonUi.enabled ? LucideGlyph.arrowRight : null,
      ),
      children: [
        if (notice != null) ...[
          const SizedBox(height: 4),
          TopNoticeBanner(notice!),
          const SizedBox(height: 4),
        ] else
          const SizedBox(height: 12),
        const HeroArt(ArtAssets.heroGender, height: 150),
        const SizedBox(height: 16),
        FText(l.genderTitle, style: AppText.h1, align: TextAlign.center),
        const SizedBox(height: 8),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: FText(l.genderDescription, style: AppText.body, align: TextAlign.center),
          ),
        ),
        const SizedBox(height: 24),
        OptionCard(
          title: l.genderFemale,
          description: l.genderFemaleDescription,
          leading: const OptionArt(ArtAssets.faceGirl),
          state: _state(Gender.female),
          onTap: locked ? null : () => onSelect(Gender.female),
        ),
        const SizedBox(height: 8),
        OptionCard(
          title: l.genderMale,
          description: l.genderMaleDescription,
          leading: OptionArt(selected == Gender.male ? ArtAssets.faceBoySelected : ArtAssets.faceBoy),
          state: _state(Gender.male),
          onTap: locked ? null : () => onSelect(Gender.male),
        ),
        const SizedBox(height: 20),
        PersistentBanner(message: locked ? l.genderLocked : l.genderPermanence, variant: BannerVariant.lock),
      ],
    );
  }
}

/// The confirm dialog of 04 ("Confirm Male?" / "Confirm Female?"). Opened with
/// `barrierDismissible: false`: a scrim tap does not close it.
class GenderConfirmDialog extends StatelessWidget {
  const GenderConfirmDialog({super.key, required this.gender, required this.onConfirm, required this.onGoBack});

  final Gender gender;
  final VoidCallback onConfirm;
  final VoidCallback onGoBack;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DilkiDialog(
      title: switch (gender) {
        Gender.female => l.genderConfirmFemale,
        Gender.male => l.genderConfirmMale,
      },
      body: l.genderConfirmBody,
      actions: [
        DilkiButton(label: l.genderConfirm, onPressed: onConfirm),
        DilkiButton(label: l.genderGoBack, kind: DilkiButtonKind.ghost, onPressed: onGoBack),
      ],
    );
  }
}
