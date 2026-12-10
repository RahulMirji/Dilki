import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/payouts/data/kyc_repository.dart';
import 'package:dilki_mobile/features/payouts/kyc/kyc_controller.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_view.dart' show payoutTypeShort;
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/status_pill.dart';
import 'package:dilki_mobile/shared/widgets/feedback/success_mark.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/kv_card.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// 51 KYC Status, drawn from one state.
class KycView extends StatelessWidget {
  const KycView({
    super.key,
    required this.state,
    required this.deviceOnline,
    required this.onBack,
    required this.onAct,
    required this.onEarnings,
    required this.onSupport,
    required this.onRetry,
  });

  final KycState state;
  final bool deviceOnline;
  final VoidCallback onBack;
  final VoidCallback onAct;
  final VoidCallback onEarnings;

  /// Null hides "Contact support" (no support link in the remote config).
  final VoidCallback? onSupport;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = state;
    final info = s is KycLoaded ? s.info : null;
    final acting = s is KycLoaded && s.acting;
    final actions = <Widget?>[
      if (info != null)
        switch (kycCtaOf(info)) {
          KycCta.start || KycCta.payoutMethod || KycCta.submit => DilkiButton(
            label: l.kycComplete,
            onPressed: deviceOnline && !acting ? onAct : null,
            loading: acting,
          ),
          KycCta.resubmit || KycCta.document => DilkiButton(
            label: info.reason == KycReason.documentUnclear ? l.kycReuploadDocument : l.kycReupload,
            onPressed: deviceOnline && !acting ? onAct : null,
            loading: acting,
          ),
          KycCta.cashOut => DilkiButton(label: l.kycBackToEarnings, onPressed: onEarnings),
          KycCta.none => null,
        },
      if (info != null && kycShowsSupport(info) && onSupport != null)
        LinkRow(label: l.kycContactSupport, onTap: onSupport),
    ].nonNulls.toList();

    return DilkiBackground(
      child: NavigationScrollFrame(
        header: DilkiTopBar(
          leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
          title: l.kycTitle,
        ),
        body: ClipRect(
          child: NavigationScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + MediaQuery.paddingOf(context).bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!deviceOnline) ...[
                  PersistentBanner(message: l.kycOffline, variant: BannerVariant.offline),
                  const SizedBox(height: 16),
                ],
                switch (s) {
                  KycLoading() => Semantics(
                    label: l.kycLoading,
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Skeleton(height: 60, radius: 14),
                        SizedBox(height: 20),
                        Skeleton(height: 128, radius: 20),
                        SizedBox(height: 52),
                        Skeleton(height: 128, radius: 20),
                      ],
                    ),
                  ),
                  KycFailed() => Padding(
                    padding: const EdgeInsets.only(top: 100),
                    child: EmptyState(
                      glyph: LucideGlyph.cloudOff,
                      title: l.kycFailedTitle,
                      body: l.kycFailedBody,
                      actionGap: 14,
                      actions: [
                        Center(
                          child: SizedBox(
                            width: 196,
                            child: DilkiButton(label: l.kycRetry, kind: DilkiButtonKind.secondary, onPressed: onRetry),
                          ),
                        ),
                      ],
                    ),
                  ),
                  KycLoaded(:final info) => _Loaded(info: info),
                },
                // Actions follow the details card, so the status, history and action scroll together.
                for (final action in actions) ...[const SizedBox(height: 20), action],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.info});

  final KycInfo info;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final method = info.payoutMethod;
    final rows = [
      if (info.panMasked case final pan?) KvRow(l.kycDetailPan, pan),
      if (info.name case final name?) KvRow(l.kycDetailName, name),
      if (method != null)
        KvRow(l.kycDetailPayout, l.hostWalletMethodMasked(payoutTypeShort(l, method.type), method.last4)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Stepper(steps: [info.identity, info.payout, info.review]),
        const SizedBox(height: 20),
        _StatusCard(info: info),
        if (rows.isNotEmpty) ...[_SectionTitle(l.kycDetails), KvCard(rows: rows, wrapLabels: true)],
      ],
    );
  }

  static (String, String) copy(AppLocalizations l, KycInfo k) => switch (k.status) {
    KycStatus.notStarted || KycStatus.draft => (l.kycNotStartedTitle, l.kycNotStartedBody),
    KycStatus.inReview => (l.kycInReviewTitle, l.kycInReviewBody),
    KycStatus.verified => (l.kycVerifiedTitle, l.kycVerifiedBody),
    KycStatus.manualReview => (l.kycInReviewTitle, l.kycInReviewBody),
    KycStatus.rejected => switch (k.reason) {
      KycReason.manualReviewRejected => (l.payoutKycRejectedTitle, l.payoutKycRejectedBody),
      KycReason.nameMismatch => (l.kycRejectedNameTitle, l.kycRejectedNameBody),
      KycReason.invalidPan => (l.kycRejectedPanTitle, l.kycRejectedPanBody),
      KycReason.pennyDropFailed => (l.kycRejectedBankTitle, l.kycRejectedBankBody),
      KycReason.documentUnclear => (l.kycRejectedDocumentTitle, l.kycRejectedDocumentBody),
      // The repository refuses REJECTED without a reason, so null is the age case only by type.
      KycReason.under18 || null => (l.kycRejectedAgeTitle, l.kycRejectedAgeBody),
    },
  };

  static StatusPill pill(AppLocalizations l, KycStatus s) => switch (s) {
    KycStatus.notStarted || KycStatus.draft => StatusPill(label: l.kycPillNotStarted, kind: StatusPillKind.neutral),
    KycStatus.inReview || KycStatus.manualReview => StatusPill(label: l.kycPillInReview, kind: StatusPillKind.review),
    KycStatus.verified => StatusPill(label: l.kycPillVerified, kind: StatusPillKind.success),
    KycStatus.rejected => StatusPill(label: l.kycActionRequired, kind: StatusPillKind.warning),
  };
}

/// Three compact, equally spaced circles with each label centered under its own circle.
class _Stepper extends StatelessWidget {
  const _Stepper({required this.steps});

  final List<KycStepState> steps;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final names = [l.kycStepIdentity, l.kycStepPayout, l.kycStepReview];
    String stateName(KycStepState s) => switch (s) {
      KycStepState.todo => l.kycStepTodo,
      KycStepState.current => l.kycStepCurrent,
      KycStepState.done => l.kycStepDone,
      KycStepState.failed => l.kycStepFailed,
    };
    return Center(
      child: ConstrainedBox(
        key: const ValueKey('kyc-stepper'),
        constraints: const BoxConstraints(maxWidth: 300),
        child: Column(
          children: [
            ExcludeSemantics(
              child: SizedBox(
                height: 32,
                child: LayoutBuilder(
                  builder: (context, bounds) => Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        left: bounds.maxWidth / 6,
                        right: bounds.maxWidth / 6,
                        child: Container(height: 2, color: AppColors.border),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < 3; i++)
                            Expanded(
                              child: Center(
                                child: _StepCircle(number: i + 1, state: steps[i]),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < 3; i++)
                  Expanded(
                    child: Semantics(
                      label: l.kycStepState(names[i], i + 1, stateName(steps[i])),
                      excludeSemantics: true,
                      child: FText(
                        names[i],
                        style: AppText.caption.copyWith(weight: FontWeight.w600),
                        color: steps[i] == KycStepState.todo ? AppColors.tertiary : AppColors.navy,
                        align: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StepCircle extends StatelessWidget {
  const _StepCircle({required this.number, required this.state});

  final int number;
  final KycStepState state;

  static const _numberStyle = FStyle(size: 13, weight: FontWeight.w700, lineHeight: 19);

  @override
  Widget build(BuildContext context) {
    final todo = state == KycStepState.todo;
    return Container(
      key: ValueKey('kyc-step-$number'),
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: todo ? AppColors.white : AppColors.blue,
        shape: BoxShape.circle,
        border: Border.all(color: todo ? AppColors.border : AppColors.white, width: 1.5),
        boxShadow: state == KycStepState.current
            ? [BoxShadow(color: AppColors.blue.withValues(alpha: 0.2), spreadRadius: 3)]
            : null,
      ),
      alignment: Alignment.center,
      child: FText(
        '$number',
        style: _numberStyle,
        color: todo ? AppColors.tertiary : AppColors.white,
        align: TextAlign.center,
      ),
    );
  }
}

/// The frosted status card owns its centered status, reviewer reason and integrated history.
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.info});

  final KycInfo info;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (title, body) = _Loaded.copy(l, info);
    final rejected = info.status == KycStatus.rejected;
    final waiting = info.status == KycStatus.inReview || info.status == KycStatus.manualReview;
    final verified = info.status == KycStatus.verified;
    final when = DateFormat('d MMM, h:mm a', Localizations.localeOf(context).toLanguageTag());
    final events = <({String title, String? time, KycEventState state})>[
      for (final e in info.timeline)
        (
          title: switch (e.kind) {
            KycEventKind.submitted => l.kycEventSubmitted,
            KycEventKind.panVerified => l.kycEventPanVerified,
            KycEventKind.bankCheck => l.kycEventBankCheck,
            KycEventKind.approved => l.kycVerificationComplete,
            KycEventKind.inReview => l.kycReviewInProgress,
          },
          time: e.at == null ? null : when.format(e.at!.toLocal()),
          state: e.state,
        ),
      if (waiting && !info.timeline.any((e) => e.kind == KycEventKind.inReview))
        (title: l.kycReviewInProgress, time: null, state: KycEventState.current),
      if (verified && !info.timeline.any((e) => e.kind == KycEventKind.approved))
        (title: l.kycVerificationComplete, time: null, state: KycEventState.done),
      if (rejected) (title: l.kycChangesRequested, time: null, state: KycEventState.failed),
    ];
    return Glass(
      key: const ValueKey('kyc-status-card'),
      radius: 24,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: info.status == KycStatus.notStarted || info.status == KycStatus.draft ? 0 : 380,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: verified
                    ? SuccessMark(key: ValueKey('kyc-verified-${info.revision}'), size: 64)
                    : _StatusIcon(rejected: rejected),
              ),
              const SizedBox(height: 12),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 270),
                  child: Semantics(
                    header: true,
                    child: FText(title, style: AppText.h3, align: TextAlign.center),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(child: _Loaded.pill(l, info.status)),
              const SizedBox(height: 12),
              if (rejected)
                DecoratedBox(
                  key: const ValueKey('kyc-reviewer-note'),
                  decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FText(l.kycReviewerNote, style: AppText.label),
                        const SizedBox(height: 4),
                        FText(body, style: AppText.body, color: AppColors.navy),
                      ],
                    ),
                  ),
                )
              else
                FText(body, style: AppText.body, align: TextAlign.center),
              if (events.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(height: 1, color: AppColors.border),
                const SizedBox(height: 14),
                for (final (i, e) in events.indexed)
                  _TimelineRow(title: e.title, time: e.time, state: e.state, last: i == events.length - 1),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.rejected});

  final bool rejected;

  @override
  Widget build(BuildContext context) {
    final color = rejected ? AppColors.warning : AppColors.blue;
    return ExcludeSemantics(
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(color: rejected ? AppColors.cream : AppColors.blueTint, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: SizedBox.square(
          dimension: 48,
          child: Stack(
            children: [
              LucideIcon(LucideGlyph.fileText, color: color, size: 40, strokeWidth: 2.5),
              Positioned(
                right: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: rejected ? AppColors.cream : AppColors.blueTint,
                    shape: BoxShape.circle,
                  ),
                  child: LucideIcon(rejected ? LucideGlyph.alertCircle : LucideGlyph.clock, color: color, size: 24),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A 14/600 Slate section title on the baseline 29 of a compact 40 px band.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 40,
    child: Align(
      alignment: Alignment.topLeft,
      child: Semantics(
        header: true,
        child: BaselineBox(
          baseline: 29,
          style: AppText.label,
          child: FText(text, style: AppText.label, color: AppColors.slate),
        ),
      ),
    ),
  );
}

/// One integrated history row: a green completed check, blue current dot, or amber action
/// indicator, joined to the next event. Text and timestamps wrap with the device text size.
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.title, required this.time, required this.state, required this.last});

  final String title;
  final String? time;
  final KycEventState state;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      KycEventState.done => AppColors.success,
      KycEventState.failed => AppColors.warning,
      KycEventState.current => AppColors.blue,
    };
    return MergeSemantics(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 20,
              child: Column(
                children: [
                  const SizedBox(height: 3),
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: state == KycEventState.failed ? AppColors.white : color,
                      shape: BoxShape.circle,
                      border: Border.all(color: color, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: state == KycEventState.done
                        ? const LucideIcon(LucideGlyph.check, size: 10, color: AppColors.white)
                        : null,
                  ),
                  if (!last)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Container(width: 2, color: AppColors.border),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 0 : 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FText(title, style: AppText.bodyMedium.copyWith(weight: FontWeight.w600)),
                    if (time case final value?) ...[const SizedBox(height: 2), FText(value, style: AppText.caption)],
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
