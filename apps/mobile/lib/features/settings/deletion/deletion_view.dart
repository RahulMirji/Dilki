import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/otp_field.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/center_state.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/checkbox.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// What the 42 page body shows.
enum DeletionBody { loading, failed, form }

/// The 42 form, already formatted for display.
class DeletionForm {
  const DeletionForm({
    required this.diamondBalance,
    required this.checked,
    required this.canDelete,
    required this.sendingCode,
    this.payoutBanner,
    this.restoreUnavailable = false,
    this.financialReference,
  });

  final int diamondBalance;
  final bool checked;
  final bool canDelete;
  final bool sendingCode;
  final bool restoreUnavailable;
  final String? financialReference;

  /// The pending-payout warning; null when nothing is pending.
  final String? payoutBanner;
}

/// 42 Account Deletion (`s42()` in `_gen/screens_h.py`): the heading, what deleting means
/// (info cards), the confirmation checkbox, and Permanently Delete Account / Keep my account.
class DeletionView extends StatelessWidget {
  const DeletionView({
    super.key,
    required this.body,
    required this.online,
    required this.onBack,
    required this.onRetry,
    this.form,
    this.failure,
    this.toast,
    this.scrollController,
    this.onChecked,
    this.onDelete,
  });

  final DeletionBody body;
  final bool online;
  final AppFailure? failure;

  /// Required when [body] is [DeletionBody.form].
  final DeletionForm? form;
  final String? toast;
  final ScrollController? scrollController;
  final VoidCallback onBack;
  final VoidCallback onRetry;
  final ValueChanged<bool>? onChecked;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final form = this.form;
    final actions = form == null
        ? const SizedBox.shrink()
        : ActionArea(
            inline: true,
            children: [
              DilkiButton(
                label: l.deletionDelete,
                kind: DilkiButtonKind.destructive,
                loading: form.sendingCode,
                onPressed: form.canDelete && online ? onDelete : null,
              ),
              DilkiButton(label: l.deletionKeep, kind: DilkiButtonKind.ghost, onPressed: onBack),
            ],
          );
    final Widget content = switch (body) {
      DeletionBody.loading => Center(
        child: Semantics(
          label: l.settingsLoading,
          child: const DilkiSpinner(color: AppColors.blue),
        ),
      ),
      DeletionBody.failed => FailureStateRegion(
        child: FailureStateCard(
          title: l.deletionLoadError,
          failure: failure,
          online: online,
          onRetry: onRetry,
          retryLabel: l.deletionRetry,
          onBack: onBack,
          backLabel: l.deletionGoBack,
        ),
      ),
      DeletionBody.form => NavigationScrollView(
        controller: scrollController,
        physics: const ClampingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24, 16, 24, mq.viewInsets.bottom + mq.padding.bottom + 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Form(form: form!, online: online, onChecked: onChecked),
            actions,
          ],
        ),
      ),
    };
    final toast = this.toast;
    return DilkiBackground(
      child: NavigationScrollFrame(
        header: DilkiTopBar(
          title: l.deletionTitle,
          leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
        ),
        body: content,
        overlays: [
          if (toast != null)
            Positioned(
              left: 24,
              right: 24,
              // 24 px above the two buttons of the action area.
              bottom: mq.padding.bottom + ActionArea.bottomGap + 56 * 2 + ActionArea.gap + 24,
              child: DilkiToast(message: toast, glyph: LucideGlyph.alertCircle),
            ),
        ],
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.form, required this.online, required this.onChecked});

  final DeletionForm form;
  final bool online;
  final ValueChanged<bool>? onChecked;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final payout = form.payoutBanner;
    final cards = [
      _InfoCard(
        glyph: LucideGlyph.gem,
        title: l.deletionDiamondsTitle,
        body: l.deletionDiamondsBody(form.diamondBalance),
        background: AppColors.coralTint,
        color: AppColors.coral,
      ),
      _InfoCard(glyph: LucideGlyph.messageCircle, title: l.deletionChatsTitle, body: l.deletionChatsBody),
      // With the payout warning the frame leaves this one out, to keep the buttons in view.
      if (payout == null)
        _InfoCard(glyph: LucideGlyph.fileText, title: l.deletionRecordsTitle, body: l.deletionRecordsBody),
    ];
    final onChecked = this.onChecked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!online) ...[
          PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
          const SizedBox(height: 12),
        ],
        Semantics(header: true, child: FText(l.deletionHeading, style: AppText.h2)),
        const SizedBox(height: 8),
        FText(l.deletionIntro, style: AppText.body),
        const SizedBox(height: 24),
        if (payout != null) ...[
          PersistentBanner(message: payout, variant: BannerVariant.warning),
          if (form.financialReference case final reference?) ...[
            const SizedBox(height: 8),
            FText(l.deletionFinancialReference(reference), style: AppText.body),
          ],
          const SizedBox(height: 16),
        ],
        if (form.restoreUnavailable) ...[
          PersistentBanner(message: l.deletionRestoreLimitWarning, variant: BannerVariant.warning),
          const SizedBox(height: 16),
        ],
        for (final card in cards) ...[card, const SizedBox(height: 12)],
        const SizedBox(height: 8),
        // `checkbox(28, y + 2)` with the Body text at x 64, 290 wide; the text toggles it too.
        MergeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onChecked == null ? null : () => onChecked(!form.checked),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 40, right: 12),
                  child: FText(
                    form.restoreUnavailable ? l.deletionNoRestoreAcknowledge : l.deletionUnderstand,
                    style: AppText.body,
                    color: AppColors.navy,
                  ),
                ),
                Positioned(
                  left: 4 - (DilkiCheckbox.size - 24) / 2,
                  top: 2 - (DilkiCheckbox.size - 24) / 2,
                  child: DilkiCheckbox(checked: form.checked, onChanged: onChecked),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// `info_card()`: a glass card, a 40 px tinted disc with the 24 px icon at (16, 16), the 15/600
/// title on the baseline 32 and the Notice body from 40, both at x 72; 72 high at least.
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.glyph,
    required this.title,
    required this.body,
    this.background = AppColors.blueTint,
    this.color = AppColors.blue,
  });

  final LucideGlyph glyph;
  final String title;
  final String body;
  final Color background;
  final Color color;

  static final _titleStyle = AppText.bodyMedium.copyWith(weight: FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 20,
      shadow: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: background, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: LucideIcon(glyph, color: color),
              ),
            ),
            Expanded(
              child: Padding(
                // The frame counts 22 px for the title line (16 + 22 + lines x 19 + 16), 2 under
                // the 40 px where the body starts; the body wraps in 254 px as the generator measures.
                padding: const EdgeInsets.only(right: 20, bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 40, child: LineText(title, style: _titleStyle, baseline: 32)),
                    FText(body, style: AppText.notice),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The resend line of the OTP sheet.
sealed class DeletionResend {
  const DeletionResend();
}

/// "Resend code in 0:42".
class DeletionResendIn extends DeletionResend {
  const DeletionResendIn(this.left);

  final Duration left;
}

class DeletionResendReady extends DeletionResend {
  const DeletionResendReady();
}

class DeletionResendSending extends DeletionResend {
  const DeletionResendSending();
}

class DeletionResendHidden extends DeletionResend {
  const DeletionResendHidden();
}

/// The step-up sheet of 42 (`otp_sheet()`): 420 px high with the home inset, the H3 title 24 px
/// from its top and the close button, the Body text at 62, the code boxes at 120, the resend line
/// on the baseline 202 (or the message at 188), and the destructive button on the home inset.
class DeletionOtpSheet extends StatelessWidget {
  const DeletionOtpSheet({
    super.key,
    required this.phone,
    required this.length,
    required this.controller,
    required this.focusNode,
    required this.resend,
    required this.onChanged,
    required this.onConfirm,
    required this.onResend,
    required this.onClose,
    this.message,
    this.fieldState = OtpFieldState.normal,
    this.deleting = false,
  });

  final String phone;
  final int length;
  final TextEditingController controller;
  final FocusNode focusNode;
  final DeletionResend resend;

  /// Why the code was not taken.
  final String? message;
  final OtpFieldState fieldState;
  final bool deleting;
  final ValueChanged<String> onChanged;
  final VoidCallback onConfirm;
  final VoidCallback onResend;
  final VoidCallback onClose;

  static const double height = 420;

  /// Minutes and seconds as the sheet draws them ("0:42").
  static String _clock(Duration left) {
    final secs = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
    return '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final bottom = mq.viewInsets.bottom > mq.padding.bottom ? mq.viewInsets.bottom : mq.padding.bottom;
    final message = this.message;
    final Widget resendLine = switch (resend) {
      DeletionResendIn(:final left) => SizedBox(
        height: 44,
        child: LineText(
          l.otpResendIn(_clock(left)),
          style: AppText.notice.copyWith(weight: FontWeight.w500),
          baseline: 26,
        ),
      ),
      DeletionResendReady() => Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          height: 44,
          child: LinkRow(label: l.otpResend, onTap: deleting ? null : onResend),
        ),
      ),
      DeletionResendSending() => SizedBox(
        height: 44,
        child: LineText(l.otpResending, style: AppText.notice, baseline: 26),
      ),
      DeletionResendHidden() => const SizedBox.shrink(),
    };
    return SizedBox(
      height: height - 34 + bottom,
      child: DilkiSheet(
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 48),
                    child: Semantics(header: true, child: FText(l.deletionOtpTitle, style: AppText.h3, maxLines: 1)),
                  ),
                  const SizedBox(height: 8),
                  FText(l.deletionOtpBody(length, phone), style: AppText.body),
                  const SizedBox(height: 14),
                  OtpField(
                    length: length,
                    controller: controller,
                    focusNode: focusNode,
                    state: fieldState,
                    onChanged: onChanged,
                    semanticLabel: l.otpFieldLabel,
                  ),
                  if (message != null) ...[const SizedBox(height: 12), InlineMessage(message: message)],
                  resendLine,
                  const SizedBox(height: 16),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) => DilkiButton(
                      label: l.deletionOtpButton,
                      kind: DilkiButtonKind.destructive,
                      loading: deleting,
                      onPressed: value.text.length == length && fieldState != OtpFieldState.disabled ? onConfirm : null,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 12,
              top: 10,
              child: Tap(
                label: l.deletionClose,
                onTap: deleting ? null : onClose,
                child: const SizedBox.square(
                  dimension: 48,
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: LucideIcon(LucideGlyph.x, color: AppColors.navy),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 42 Deleted (`center_state('check-circle', ...)` in Slate on Card Border): the date and OK.
class DeletionDoneView extends StatelessWidget {
  const DeletionDoneView({super.key, required this.deleteAt, required this.busy, required this.onOk});

  final DateTime deleteAt;
  final bool busy;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return CenterState(
      glyph: LucideGlyph.checkCircle,
      color: AppColors.slate,
      background: AppColors.cardBorder,
      title: l.deletionDoneTitle,
      body: l.deletionDoneBody(deleteAt),
      actions: [DilkiButton(label: l.deletionOk, loading: busy, onPressed: onOk)],
    );
  }
}
