import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/payouts/data/payout_method_repository.dart';
import 'package:frndu_mobile/features/payouts/data/payout_models.dart';
import 'package:frndu_mobile/features/payouts/setup/payout_setup_controller.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/frndu_input.dart';
import 'package:frndu_mobile/shared/widgets/layout/action_area.dart';
import 'package:frndu_mobile/shared/widgets/layout/empty_state.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/selection/option_card.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';
import 'package:intl/intl.dart';

/// What the body of 33 shows.
enum PayoutSetupBody { loading, failed, list, form }

/// One text field of the 33 forms.
class PayoutFieldUi {
  const PayoutFieldUi({required this.controller, required this.focusNode, required this.error});

  final TextEditingController controller;
  final FocusNode focusNode;

  /// Shows the field's error rim and message.
  final bool error;
}

/// 33 Withdrawal Method Setup, drawn from its inputs: the method list, or the UPI or bank form.
class PayoutSetupView extends StatelessWidget {
  const PayoutSetupView({
    super.key,
    required this.body,
    required this.deviceOnline,
    required this.selected,
    required this.cooldown,
    required this.fields,
    required this.canSubmit,
    required this.submitting,
    required this.onBack,
    required this.onSelect,
    required this.onContinue,
    required this.onSubmit,
    required this.onRetry,
    required this.onEdited,
  });

  final PayoutSetupBody body;
  final bool deviceOnline;
  final PayoutMethodType? selected;
  final PayoutCooldown? cooldown;

  /// The fields of the open form, keyed by field; unused while the list shows.
  final Map<PayoutField, PayoutFieldUi> fields;
  final bool canSubmit;
  final bool submitting;
  final VoidCallback onBack;
  final ValueChanged<PayoutMethodType> onSelect;
  final VoidCallback onContinue;
  final VoidCallback onSubmit;
  final VoidCallback onRetry;
  final ValueChanged<PayoutField> onEdited;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final action = switch (body) {
      PayoutSetupBody.list => FrnduButton(
        label: l.payoutSetupContinue,
        onPressed: selected != null ? onContinue : null,
      ),
      PayoutSetupBody.form => FrnduButton(
        label: l.payoutSetupSubmit,
        onPressed: canSubmit && deviceOnline && !submitting ? onSubmit : null,
        loading: submitting,
      ),
      _ => null,
    };
    // The content runs on behind the action to the bottom edge; its end scrolls 24 px above it
    // (the 56 px button and the area's 16 px under it, above the home indicator).
    final endRoom = action == null ? mq.padding.bottom : 56 + ActionArea.bottomGap + mq.padding.bottom;
    return FrnduBackground(
      child: Stack(
        children: [
          Positioned.fill(
            top: mq.padding.top + FrnduTopBar.height,
            child: ClipRect(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + endRoom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!deviceOnline) ...[
                      PersistentBanner(message: l.payoutSetupOffline, variant: BannerVariant.offline),
                      const SizedBox(height: 16),
                    ],
                    ...switch (body) {
                      PayoutSetupBody.loading => [_Loading(label: l.payoutSetupLoading)],
                      PayoutSetupBody.failed => [
                        Padding(
                          padding: const EdgeInsets.only(top: 120),
                          child: EmptyState(
                            glyph: LucideGlyph.cloudOff,
                            title: l.payoutSetupFailedTitle,
                            body: l.payoutSetupFailedBody,
                            actionGap: 14,
                            actions: [
                              Center(
                                child: SizedBox(
                                  width: 196,
                                  child: FrnduButton(
                                    label: l.payoutSetupRetry,
                                    kind: FrnduButtonKind.secondary,
                                    onPressed: onRetry,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      PayoutSetupBody.list => _list(context, l),
                      PayoutSetupBody.form => _form(l),
                    },
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: mq.padding.top,
            child: FrnduTopBar(
              leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
              title: l.payoutSetupTitle,
            ),
          ),
          if (action != null) Positioned(left: 0, right: 0, bottom: 0, child: ActionArea(children: [action])),
        ],
      ),
    );
  }

  List<Widget> _list(BuildContext context, AppLocalizations l) {
    final c = cooldown;
    final dayMonth = DateFormat('d MMM', Localizations.localeOf(context).toLanguageTag());
    String day(DateTime d) => dayMonth.format(d.toLocal());
    final options = [
      (PayoutMethodType.upi, LucideGlyph.smartphone, l.payoutSetupUpi, l.payoutSetupUpiDescription),
      (PayoutMethodType.bank, LucideGlyph.landmark, l.payoutSetupBank, l.payoutSetupBankDescription),
      (PayoutMethodType.paypal, LucideGlyph.globe, l.payoutSetupPaypal, l.payoutSetupPaypalDescription),
      (PayoutMethodType.localWallet, LucideGlyph.wallet, l.payoutSetupLocalWallet, l.payoutSetupLocalWalletDescription),
    ];
    return [
      if (c != null) ...[
        PersistentBanner(
          message: l.payoutSetupCooldown(day(c.changedAt), day(c.withdrawAfter)),
          variant: BannerVariant.clock,
        ),
        const SizedBox(height: 16),
      ],
      _Title(l.payoutSetupQuestion),
      const SizedBox(height: 16),
      for (final (i, (type, glyph, title, description)) in options.indexed) ...[
        if (i > 0) const SizedBox(height: 12),
        OptionCard(
          title: title,
          description: description,
          leading: OptionIconCircle(glyph, selected: selected == type),
          state: selected == type ? OptionCardState.selected : OptionCardState.unselected,
          onTap: () => onSelect(type),
        ),
      ],
    ];
  }

  List<Widget> _form(AppLocalizations l) {
    final bank = selected == PayoutMethodType.bank;
    final order = payoutFieldsOf(bank ? PayoutMethodType.bank : PayoutMethodType.upi);
    // 16 px between blocks; after an error message 15, as its 20 px row (the icon) is 1 px
    // taller than its 19 px line.
    var afterError = false;
    final children = <Widget>[_Title(bank ? l.payoutSetupBankTitle : l.payoutSetupUpiTitle)];
    for (final field in order) {
      final ui = fields[field];
      if (ui == null) continue;
      children.addAll(_field(l, field, ui, gap: afterError ? 15 : 16));
      afterError = ui.error;
    }
    return [
      ...children,
      SizedBox(height: afterError ? 15 : 16),
      InlineMessage(message: l.payoutSetupNote, color: AppColors.slate, glyph: LucideGlyph.lock),
    ];
  }

  List<Widget> _field(AppLocalizations l, PayoutField field, PayoutFieldUi ui, {required double gap}) {
    final (label, hint, error) = switch (field) {
      PayoutField.name => (l.payoutSetupNameLabel, l.payoutSetupNameLabel, l.payoutSetupNameError),
      PayoutField.upi => (l.payoutSetupUpiLabel, l.payoutSetupUpiHint, l.payoutSetupUpiError),
      PayoutField.account => (l.payoutSetupAccountLabel, l.payoutSetupAccountLabel, l.payoutSetupAccountError),
      PayoutField.ifsc => (l.payoutSetupIfscLabel, l.payoutSetupIfscLabel, l.payoutSetupIfscError),
      PayoutField.pan => (l.payoutSetupPanLabel, l.payoutSetupPanLabel, l.payoutSetupPanError),
    };
    final upper = field == PayoutField.pan || field == PayoutField.ifsc;
    return [
      SizedBox(height: gap),
      _FieldLabel(label),
      const SizedBox(height: 4),
      FrnduTextInput(
        controller: ui.controller,
        focusNode: ui.focusNode,
        hint: hint,
        semanticLabel: label,
        look: ui.error ? FrnduInputLook.error : FrnduInputLook.normal,
        onChanged: (_) => onEdited(field),
        textInputAction: field == PayoutField.pan ? TextInputAction.done : TextInputAction.next,
        keyboardType: switch (field) {
          PayoutField.account => TextInputType.number,
          PayoutField.upi => TextInputType.emailAddress,
          _ => TextInputType.text,
        },
        textCapitalization: switch (field) {
          PayoutField.name => TextCapitalization.words,
          PayoutField.pan || PayoutField.ifsc => TextCapitalization.characters,
          _ => TextCapitalization.none,
        },
        autofillHints: field == PayoutField.name ? const [AutofillHints.name] : null,
        inputFormatters: [
          if (field == PayoutField.account) FilteringTextInputFormatter.digitsOnly,
          if (field == PayoutField.account) LengthLimitingTextInputFormatter(18),
          if (upper) const _UpperCase(),
          if (upper) LengthLimitingTextInputFormatter(field == PayoutField.pan ? 10 : 11),
        ],
        unfocusedDisplay: field == PayoutField.account ? maskAccountNumber : null,
        unfocusedSemanticsValue: field == PayoutField.account ? (v) => l.payoutSetupAccountMasked(_lastFour(v)) : null,
        sensitive: field != PayoutField.name,
      ),
      if (ui.error) ...[const SizedBox(height: 8), InlineMessage(message: error)],
    ];
  }
}

/// The account number as the frames show it once entered: two groups of dots and the last four.
String? maskAccountNumber(String value) {
  final v = value.trim();
  if (v.length <= 4) return null;
  return '•••• •••• ${_lastFour(v)}';
}

String _lastFour(String value) {
  final v = value.trim();
  return v.length <= 4 ? v : v.substring(v.length - 4);
}

class _UpperCase extends TextInputFormatter {
  const _UpperCase();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}

/// H3 title of the body, a header for screen readers.
class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(header: true, child: FText(text, style: AppText.h3));
}

/// A field label (14/600 Navy) on the baseline 15 of a 20 px row.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: 20,
      child: Align(
        alignment: Alignment.topLeft,
        child: BaselineBox(
          baseline: 15,
          style: AppText.label,
          child: FText(label, style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    ),
  );
}

class _Loading extends StatelessWidget {
  const _Loading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Skeleton(width: 260, height: 26),
        SizedBox(height: 28),
        Skeleton(height: 72, radius: 20),
        SizedBox(height: 12),
        Skeleton(height: 72, radius: 20),
        SizedBox(height: 12),
        Skeleton(height: 72, radius: 20),
        SizedBox(height: 12),
        Skeleton(height: 72, radius: 20),
      ],
    ),
  );
}
