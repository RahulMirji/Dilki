import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/art/art_assets.g.dart';
import 'package:frndu_mobile/shared/art/art_image.dart';
import 'package:frndu_mobile/shared/widgets/buttons/button_ui.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/phone_field.dart';
import 'package:frndu_mobile/shared/widgets/layout/onboarding_form.dart';
import 'package:frndu_mobile/shared/widgets/legal_line.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

// ButtonUi lives in shared/widgets/buttons (review L-04). Re-exported until the other
// features import it from there; then this line goes.
export 'package:frndu_mobile/shared/widgets/buttons/button_ui.dart' show ButtonUi;

/// 02 Phone Input, drawn from its inputs (see `PhoneScreen` for the wiring).
class PhoneView extends StatelessWidget {
  const PhoneView({
    super.key,
    required this.isoCode,
    required this.dialCode,
    required this.controller,
    required this.focusNode,
    required this.fieldKey,
    required this.message,
    required this.fieldError,
    required this.offline,
    required this.button,
    required this.onBack,
    required this.onCountryTap,
    required this.onChanged,
    required this.onSend,
    required this.onTerms,
    required this.onPrivacy,
    this.scrollController,
    this.inputFormatters = const [],
  });

  final String? isoCode;
  final String? dialCode;
  final TextEditingController controller;
  final FocusNode focusNode;
  final GlobalKey fieldKey;

  /// The message under the field (every 02 message is an error).
  final String? message;
  final bool fieldError;
  final bool offline;
  final ButtonUi button;
  final VoidCallback onBack;
  final VoidCallback onCountryTap;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
  final ScrollController? scrollController;
  final List<TextInputFormatter> inputFormatters;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return OnboardingForm(
      scrollController: scrollController,
      topBar: FrnduTopBar(
        leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
        center: StepProgress(step: 1, total: 7, semanticLabel: l.stepOf(1, 7)),
      ),
      action: FrnduButton(
        label: l.sendCode,
        onPressed: button == ButtonUi.disabled ? null : onSend,
        loading: button == ButtonUi.loading,
        iconRight: button == ButtonUi.enabled ? LucideGlyph.arrowRight : null,
      ),
      legal: LegalLine(
        template: l.legalAgreement(LegalLine.termsToken, LegalLine.privacyToken),
        termsLabel: l.termsLink,
        privacyLabel: l.privacyLink,
        onTerms: onTerms,
        onPrivacy: onPrivacy,
      ),
      children: [
        if (offline) ...[
          const SizedBox(height: 4),
          PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
          const SizedBox(height: 4),
        ] else
          const SizedBox(height: 16),
        const HeroArt(ArtAssets.heroPhoneCall, height: 164),
        const SizedBox(height: 20),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: FText(l.phoneTitle, style: AppText.h1, align: TextAlign.center),
          ),
        ),
        const SizedBox(height: 8),
        FText(l.phoneDescription, style: AppText.bodyLarge, align: TextAlign.center),
        const SizedBox(height: 24),
        KeyedSubtree(
          key: fieldKey,
          child: PhoneField(
            isoCode: isoCode,
            dialCode: dialCode,
            controller: controller,
            focusNode: focusNode,
            hint: l.phoneHint,
            onCountryTap: onCountryTap,
            countrySemanticLabel: dialCode == null ? l.phoneCountryButtonEmpty : l.phoneCountryButton('+$dialCode'),
            fieldSemanticLabel: l.phoneFieldLabel,
            state: fieldError ? InputVisualState.error : InputVisualState.normal,
            onChanged: onChanged,
            inputFormatters: inputFormatters,
          ),
        ),
        const SizedBox(height: 8),
        // The message slot keeps two lines of height, so nothing moves when a message appears.
        SizedBox(
          height: 38,
          child: message == null
              ? null
              : Align(
                  alignment: Alignment.topLeft,
                  child: InlineMessage(message: message!),
                ),
        ),
        const SizedBox(height: 4),
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LucideIcon(LucideGlyph.lock, size: 20, color: AppColors.slate),
              const SizedBox(width: 8),
              Flexible(
                child: BaselineBox(
                  baseline: 15,
                  style: AppText.notice,
                  child: FText(l.phonePrivacy, style: AppText.notice),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
