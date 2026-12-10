import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/features/auth/shared/auth_entry_layout.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/inputs/otp_field.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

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
    this.onLanguage,
  });

  final String phoneDisplay;

  /// Boxes to draw; null when `GET /config` gave no OTP length (the error state, no boxes).
  final int? length;
  final TextEditingController controller;
  final FocusNode focusNode;

  /// Retains the form and focused code input as the keyboard layout changes.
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
  final VoidCallback? onLanguage;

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

    return AuthEntryLayout(
      focusNode: focusNode,
      onBack: onBack,
      onLanguage: onLanguage,
      scrollController: scrollController,
      action: DilkiButton(
        label: l.verify,
        onPressed: button == ButtonUi.disabled ? null : onVerify,
        loading: button == ButtonUi.loading,
      ),
      fields: Column(
        key: titleKey,
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (offline) ...[
                PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
                const SizedBox(height: 8),
              ],
              FText(l.otpTitle, style: AppText.display),
              const SizedBox(height: 4),
              FText.rich(sentTo, style: AppText.body),
              // The link's 44 px touch row starts 6 px above the end of the line above it.
              Transform.translate(
                offset: const Offset(0, -6),
                child: LinkRow(label: l.changeNumber, onTap: onChangeNumber),
              ),
            ],
          ),
          Column(
            children: [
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
              if (message != null) ...[
                const SizedBox(height: 8),
                Center(child: InlineMessage(message: message!, shrinkWrap: true)),
              ],
              const SizedBox(height: 4),
              SizedBox(height: 44, child: _resend(l)),
              if (toast != null) DilkiToast(message: toast!),
            ],
          ),
        ],
      ),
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
              child: DilkiSpinner(color: AppColors.blue, radius: 7),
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
