import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/art/art_assets.g.dart';
import 'package:frndu_mobile/shared/art/art_image.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/buttons/link_row.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/feedback/spinner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/otp_field.dart';
import 'package:frndu_mobile/shared/widgets/layout/onboarding_form.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

sealed class ResendUi {
  const ResendUi();
}

class ResendCountdown extends ResendUi {
  const ResendCountdown(this.time);

  final String time;
}

class ResendAvailable extends ResendUi {
  const ResendAvailable();
}

class ResendSending extends ResendUi {
  const ResendSending();
}

class ResendHidden extends ResendUi {
  const ResendHidden();
}

/// 03 SMS OTP, drawn from its inputs (see `OtpScreen` for the wiring).
class OtpView extends StatelessWidget {
  const OtpView({
    super.key,
    required this.phoneDisplay,
    required this.length,
    required this.controller,
    required this.focusNode,
    required this.titleKey,
    required this.fieldState,
    required this.message,
    required this.resend,
    required this.offline,
    required this.button,
    required this.toast,
    required this.onBack,
    required this.onChangeNumber,
    required this.onChanged,
    required this.onResend,
    required this.onVerify,
    this.scrollController,
  });

  final String phoneDisplay;

  /// Boxes to draw; null when `GET /config` gave no OTP length (the error state, no boxes).
  final int? length;
  final TextEditingController controller;
  final FocusNode focusNode;
  final GlobalKey titleKey;
  final OtpFieldState fieldState;
  final String? message;
  final ResendUi resend;
  final bool offline;
  final ButtonUi button;
  final String? toast;
  final VoidCallback onBack;
  final VoidCallback onChangeNumber;
  final ValueChanged<String> onChanged;
  final VoidCallback onResend;
  final VoidCallback? onVerify;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const token = '\u2063PHONE\u2063';
    final parts = l.otpSentTo(token).split(token);
    final sentTo = TextSpan(
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0)
            TextSpan(
              text: phoneDisplay,
              style: AppText.body.textStyle(color: AppColors.navy, weight: FontWeight.w500),
            ),
          if (parts[i].isNotEmpty) TextSpan(text: parts[i]),
        ],
      ],
    );

    return OnboardingForm(
      scrollController: scrollController,
      topBar: FrnduTopBar(
        leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
        center: StepProgress(step: 2, total: 7, semanticLabel: l.stepOf(2, 7)),
      ),
      action: FrnduButton(
        label: l.verify,
        onPressed: button == ButtonUi.disabled ? null : onVerify,
        loading: button == ButtonUi.loading,
        iconRight: button == ButtonUi.enabled ? LucideGlyph.arrowRight : null,
      ),
      overlay: toast == null
          ? null
          : (actionTop) => Positioned(
              left: 24,
              right: 24,
              top: actionTop - 24 - 48,
              child: FrnduToast(message: toast!),
            ),
      children: [
        if (offline) ...[
          const SizedBox(height: 4),
          PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
        ] else
          const SizedBox(height: 12),
        const HeroArt(ArtAssets.heroPhoneOtp, height: 164),
        const SizedBox(height: 16),
        KeyedSubtree(
          key: titleKey,
          child: FText(l.otpTitle, style: AppText.h1, align: TextAlign.center),
        ),
        const SizedBox(height: 8),
        FText.rich(sentTo, style: AppText.body, align: TextAlign.center),
        // The link's 44 px touch row starts 6 px above the end of the line above it.
        Transform.translate(
          offset: const Offset(0, -6),
          child: LinkRow(label: l.changeNumber, onTap: onChangeNumber),
        ),
        const SizedBox(height: 10),
        if (length case final length?)
          OtpField(
            length: length,
            controller: controller,
            focusNode: focusNode,
            state: fieldState,
            onChanged: onChanged,
            semanticLabel: l.otpFieldLabel,
            autofocus: true,
          )
        else
          const SizedBox(height: 56),
        const SizedBox(height: 12),
        SizedBox(
          height: 19,
          child: message == null
              ? null
              : OverflowBox(
                  maxHeight: double.infinity,
                  alignment: Alignment.topCenter,
                  child: Center(child: InlineMessage(message: message!, shrinkWrap: true)),
                ),
        ),
        const SizedBox(height: 8),
        SizedBox(height: 44, child: _resend(l)),
      ],
    );
  }

  Widget? _resend(AppLocalizations l) {
    return switch (resend) {
      ResendCountdown(:final time) => Align(
        alignment: Alignment.topCenter,
        child: BaselineBox(
          baseline: 26,
          style: AppText.notice,
          child: FText(l.otpResendIn(time), style: AppText.notice),
        ),
      ),
      ResendAvailable() => LinkRow(label: l.otpResend, onTap: onResend),
      ResendSending() => Align(
        alignment: Alignment.topCenter,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 21 - 8.2),
              child: FrnduSpinner(color: AppColors.blue, radius: 7),
            ),
            const SizedBox(width: 16 - 8.2),
            BaselineBox(
              baseline: 26,
              style: AppText.notice,
              child: FText(l.otpResending, style: AppText.notice),
            ),
          ],
        ),
      ),
      ResendHidden() => null,
    };
  }
}
