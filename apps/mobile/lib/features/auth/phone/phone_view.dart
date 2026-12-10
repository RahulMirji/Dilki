import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/auth/shared/auth_entry_layout.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/button_ui.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/phone_field.dart';
import 'package:dilki_mobile/shared/widgets/legal_line.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

// ButtonUi lives in shared/widgets/buttons (review L-04). Re-exported until the other
// features import it from there; then this line goes.
export 'package:dilki_mobile/shared/widgets/buttons/button_ui.dart' show ButtonUi;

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
    required this.onChanged,
    required this.onSend,
    required this.onTerms,
    required this.onPrivacy,
    this.onLanguage,
    this.showBack = true,
    this.scrollController,
    this.inputFormatters = const [],
  });

  /// The fixed country (India): its ISO code for the flag and its dial code without the plus.
  final String isoCode;
  final String dialCode;
  final TextEditingController controller;
  final FocusNode focusNode;
  final GlobalKey fieldKey;

  /// The message under the field (every 02 message is an error).
  final String? message;
  final bool fieldError;
  final bool offline;
  final ButtonUi button;
  final VoidCallback onBack;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
  final VoidCallback? onLanguage;
  final bool showBack;
  final ScrollController? scrollController;
  final List<TextInputFormatter> inputFormatters;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final action = DilkiButton(
      label: l.phoneGetOtp,
      onPressed: button == ButtonUi.disabled ? null : onSend,
      loading: button == ButtonUi.loading,
    );
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FText(l.phoneTitle, style: AppText.display),
        const SizedBox(height: 12),
        FText(l.phoneDescription, style: AppText.body),
        const SizedBox(height: 12),
        if (offline) ...[
          PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
          const SizedBox(height: 8),
        ],
        FText(l.phoneFieldLabel, style: AppText.label),
        const SizedBox(height: 8),
        KeyedSubtree(
          key: fieldKey,
          child: PhoneField(
            isoCode: isoCode,
            dialCode: dialCode,
            controller: controller,
            focusNode: focusNode,
            hint: l.phoneEntryHint,
            countrySemanticLabel: l.phoneCountryCode('+$dialCode'),
            fieldSemanticLabel: l.phoneFieldLabel,
            state: fieldError ? InputVisualState.error : InputVisualState.normal,
            onChanged: onChanged,
            inputFormatters: inputFormatters,
          ),
        ),
        if (message != null) ...[const SizedBox(height: 8), InlineMessage(message: message!)],
      ],
    );
    final privacy = Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LucideIcon(LucideGlyph.lock, size: 20, color: AppColors.slate),
            const SizedBox(width: 8),
            Expanded(child: FText(l.phonePrivacy, style: AppText.notice)),
          ],
        ),
        const SizedBox(height: 12),
        LegalLine(
          template: l.legalAgreement(LegalLine.termsToken, LegalLine.privacyToken),
          termsLabel: l.termsLink,
          privacyLabel: l.privacyLink,
          onTerms: onTerms,
          onPrivacy: onPrivacy,
        ),
      ],
    );

    return AuthEntryLayout(
      fields: fields,
      action: action,
      afterAction: privacy,
      focusNode: focusNode,
      onBack: onBack,
      showBack: showBack,
      onLanguage: onLanguage,
      scrollController: scrollController,
    );
  }
}
