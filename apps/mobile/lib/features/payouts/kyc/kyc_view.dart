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
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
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
    required this.onCashOut,
    required this.onSupport,
    required this.onRetry,
  });

  final KycState state;
  final bool deviceOnline;
  final VoidCallback onBack;
  final VoidCallback onAct;
  final VoidCallback onCashOut;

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
          KycCta.start => DilkiButton(
            label: l.kycComplete,
            onPressed: deviceOnline && !acting ? onAct : null,
            loading: acting,
          ),
          KycCta.resubmit => DilkiButton(
            label: l.kycReupload,
            onPressed: deviceOnline && !acting ? onAct : null,
            loading: acting,
          ),
          KycCta.cashOut => DilkiButton(label: l.kycCashOut, onPressed: deviceOnline ? onCashOut : null),
          KycCta.none => null,
        },
      if (info != null && kycShowsSupport(info) && onSupport != null)
        LinkRow(label: l.kycContactSupport, onTap: onSupport),
    ].nonNulls.toList();

    final pad = MediaQuery.paddingOf(context);
    // The content runs on behind the actions to the bottom edge; its end scrolls 24 px above
    // them (buttons 56 high, link rows 44, 12 px apart, the area's 16 px above the home indicator).
    var endRoom = pad.bottom;
    for (final (i, a) in actions.indexed) {
      endRoom += (a is LinkRow ? 44 : 56) + (i == 0 ? ActionArea.bottomGap : ActionArea.gap);
    }
    return DilkiBackground(
      child: Stack(
        children: [
          Positioned.fill(
            top: pad.top + DilkiTopBar.height,
            child: ClipRect(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + endRoom),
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
                                child: DilkiButton(
                                  label: l.kycRetry,
                                  kind: DilkiButtonKind.secondary,
                                  onPressed: onRetry,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      KycLoaded(:final info) => _Loaded(info: info),
                    },
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: pad.top,
            child: DilkiTopBar(
              leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
              title: l.kycTitle,
            ),
          ),
          if (actions.isNotEmpty) Positioned(left: 0, right: 0, bottom: 0, child: ActionArea(children: actions)),
        ],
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
    final locale = Localizations.localeOf(context).toLanguageTag();
    final when = DateFormat('d MMM, h:mm a', locale);
    final method = info.payoutMethod;
    final rows = [
      if (info.panMasked case final pan?) KvRow(l.kycDetailPan, pan),
      if (info.name case final name?) KvRow(l.kycDetailName, name),
      if (method != null)
        KvRow(l.kycDetailPayout, l.hostWalletMethodMasked(payoutTypeShort(l, method.type), method.last4)),
    ];
    final (title, body) = _copy(l, info);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Stepper(steps: [info.identity, info.payout, info.review]),
        const SizedBox(height: 20),
        _StatusCard(title: title, body: body, pill: _pill(l, info.status)),
        if (rows.isNotEmpty) ...[_SectionTitle(l.kycDetails), KvCard(rows: rows)],
        if (info.timeline.isNotEmpty) ...[
          _SectionTitle(l.kycTimeline),
          const SizedBox(height: 2),
          for (final (i, e) in info.timeline.indexed)
            _TimelineRow(
              event: e,
              title: switch (e.kind) {
                KycEventKind.submitted => l.kycEventSubmitted,
                KycEventKind.panVerified => l.kycEventPanVerified,
                KycEventKind.bankCheck => l.kycEventBankCheck,
                KycEventKind.approved => l.kycEventApproved,
                KycEventKind.inReview => l.kycEventInReview,
              },
              time: switch (e.at) {
                final at? => when.format(at.toLocal()),
                null => l.kycEventNow,
              },
              last: i == info.timeline.length - 1,
            ),
        ],
      ],
    );
  }

  static (String, String) _copy(AppLocalizations l, KycInfo k) => switch (k.status) {
    KycStatus.notStarted => (l.kycNotStartedTitle, l.kycNotStartedBody),
    KycStatus.inReview => (l.kycInReviewTitle, l.kycInReviewBody),
    KycStatus.verified => (l.kycVerifiedTitle, l.kycVerifiedBody),
    KycStatus.manualReview => (l.kycManualTitle, l.kycManualBody),
    KycStatus.rejected => switch (k.reason) {
      KycReason.nameMismatch => (l.kycRejectedNameTitle, l.kycRejectedNameBody),
      KycReason.invalidPan => (l.kycRejectedPanTitle, l.kycRejectedPanBody),
      KycReason.pennyDropFailed => (l.kycRejectedBankTitle, l.kycRejectedBankBody),
      KycReason.documentUnclear => (l.kycRejectedDocumentTitle, l.kycRejectedDocumentBody),
      // The repository refuses REJECTED without a reason, so null is the age case only by type.
      KycReason.under18 || null => (l.kycRejectedAgeTitle, l.kycRejectedAgeBody),
    },
  };

  static StatusPill _pill(AppLocalizations l, KycStatus s) => switch (s) {
    KycStatus.notStarted => StatusPill(label: l.kycPillNotStarted, kind: StatusPillKind.neutral),
    KycStatus.inReview || KycStatus.manualReview => StatusPill(label: l.kycPillInReview, kind: StatusPillKind.review),
    KycStatus.verified => StatusPill(label: l.kycPillVerified, kind: StatusPillKind.success),
    KycStatus.rejected => StatusPill(label: l.kycPillRejected, kind: StatusPillKind.failed),
  };
}

/// Three 28 px step circles joined by 2 px lines (4 px from each circle), labels on the
/// baseline 20 px under the circles: the first left, the middle centered, the last right.
class _Stepper extends StatelessWidget {
  const _Stepper({required this.steps});

  final List<KycStepState> steps;

  static final _labelStyle = AppText.caption.copyWith(weight: FontWeight.w600);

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
    Widget label(int i, TextAlign align) => Semantics(
      label: l.kycStepState(names[i], i + 1, stateName(steps[i])),
      excludeSemantics: true,
      child: BaselineBox(
        baseline: 20,
        style: _labelStyle,
        child: FText(
          names[i],
          style: _labelStyle,
          color: steps[i] == KycStepState.todo ? AppColors.tertiary : AppColors.navy,
          align: align,
          maxLines: 1,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) ...[
                  const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        color: steps[i - 1] == KycStepState.done ? AppColors.success : AppColors.border,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                _StepCircle(number: i + 1, state: steps[i]),
              ],
            ],
          ),
        ),
        SizedBox(
          height: 32,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Align(alignment: Alignment.topLeft, child: label(0, TextAlign.start)),
              ),
              label(1, TextAlign.center),
              Expanded(
                child: Align(alignment: Alignment.topRight, child: label(2, TextAlign.end)),
              ),
            ],
          ),
        ),
      ],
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
    final (fill, border) = switch (state) {
      KycStepState.done => (AppColors.success, null),
      KycStepState.failed => (AppColors.error, null),
      KycStepState.current => (AppColors.blue, null),
      KycStepState.todo => (AppColors.white, AppColors.border),
    };
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: border == null
            ? null
            : Border.all(color: border, width: 1.5, strokeAlign: BorderSide.strokeAlignCenter),
      ),
      alignment: Alignment.topCenter,
      child: switch (state) {
        KycStepState.done => const Padding(
          padding: EdgeInsets.only(top: 6),
          child: LucideIcon(LucideGlyph.check, size: 16, color: AppColors.white),
        ),
        KycStepState.failed => const Padding(
          padding: EdgeInsets.only(top: 6),
          child: LucideIcon(LucideGlyph.x, size: 16, color: AppColors.white),
        ),
        _ => BaselineBox(
          baseline: 19,
          style: _numberStyle,
          child: FText(
            '$number',
            style: _numberStyle,
            color: state == KycStepState.current ? AppColors.white : AppColors.tertiary,
            align: TextAlign.center,
          ),
        ),
      },
    );
  }
}

/// The frosted status card (at least 128 high): the H4 title (wrapping beside the pill), the
/// pill 2 px below the top padding, the body 4 px under the title.
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.title, required this.body, required this.pill});

  final String title;
  final String body;
  final Widget pill;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 20,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 128),
        child: Padding(
          // 12 below the body: a two-line title and body end 12 px above the 128 px card's edge.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Semantics(header: true, child: FText(title, style: AppText.h4)),
                  ),
                  const SizedBox(width: 12),
                  Padding(padding: const EdgeInsets.only(top: 2), child: pill),
                ],
              ),
              const SizedBox(height: 4),
              FText(body, style: AppText.body),
            ],
          ),
        ),
      ),
    );
  }
}

/// A 14/600 Slate section title on the baseline 39 of a 52 px band.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: Align(
      alignment: Alignment.topLeft,
      child: Semantics(
        header: true,
        child: BaselineBox(
          baseline: 39,
          style: AppText.label,
          child: FText(text, style: AppText.label, color: AppColors.slate),
        ),
      ),
    ),
  );
}

/// One timeline entry, 52 px apart: a 16 px dot at x 8 (green with a check when done, red
/// when failed, Blue now), a 2 px line down to the next dot, the title (15/500) on the baseline
/// 13 and the time (12/500 Slate) on 31, both from x 36.
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event, required this.title, required this.time, required this.last});

  final KycEvent event;
  final String title;
  final String time;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final color = switch (event.state) {
      KycEventState.done => AppColors.success,
      KycEventState.failed => AppColors.error,
      KycEventState.current => AppColors.blue,
    };
    return MergeSemantics(
      child: SizedBox(
        height: last ? null : 52,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 36,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: event.state == KycEventState.done
                          ? const LucideIcon(LucideGlyph.check, size: 10, color: AppColors.white)
                          : null,
                    ),
                  ),
                  if (!last)
                    Padding(
                      padding: const EdgeInsets.only(left: 15),
                      child: Container(width: 2, height: 36, color: AppColors.border),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 18,
                    child: BaselineBox(
                      baseline: 13,
                      style: AppText.bodyMedium,
                      child: FText(title, style: AppText.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  SizedBox(
                    height: 18,
                    child: BaselineBox(
                      baseline: 13,
                      style: AppText.caption,
                      child: FText(time, style: AppText.caption),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
