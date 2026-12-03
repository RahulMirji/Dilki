import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/safety/center/safety_controller.dart';
import 'package:dilki_mobile/features/safety/data/safety_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/art/decor.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/under_action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// 59 Safety Center: the hero, the tips and protections (app copy), the report and block
/// links, the account country's helplines from `GET /safety`, and "Report an emergency".
class SafetyView extends StatelessWidget {
  const SafetyView({
    super.key,
    required this.state,
    required this.onBack,
    required this.onHowToReport,
    required this.onBlockedUsers,
    required this.onGuidelines,
    required this.onCall,
    required this.onRetry,
    required this.onEmergency,
    this.scrollController,
  });

  final SafetyState state;
  final VoidCallback onBack;
  final VoidCallback onHowToReport;
  final VoidCallback onBlockedUsers;
  final VoidCallback onGuidelines;
  final ValueChanged<Helpline> onCall;
  final VoidCallback onRetry;
  final VoidCallback onEmergency;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tips = [
      (LucideGlyph.lock, l.safetyTipPrivateTitle, l.safetyTipPrivateBody),
      (LucideGlyph.coins, l.safetyTipMoneyTitle, l.safetyTipMoneyBody),
      (LucideGlyph.smartphone, l.safetyTipStayTitle, l.safetyTipStayBody),
      (LucideGlyph.alertTriangle, l.safetyTipScamsTitle, l.safetyTipScamsBody),
    ];
    final protections = [
      (LucideGlyph.badgeCheck, l.safetyProtectVerifiedTitle, l.safetyProtectVerifiedBody),
      (LucideGlyph.eyeOff, l.safetyProtectContactTitle, l.safetyProtectContactBody),
      (LucideGlyph.shield, l.safetyProtectModeratedTitle, l.safetyProtectModeratedBody),
    ];
    // The content runs on behind the action area to the bottom edge; scrolled to its end it
    // stops 24 px (its end padding) + 16 px above the button.
    Widget content(double endPadding) => SingleChildScrollView(
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + endPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Hero(),
          const SizedBox(height: 24),
          _SectionLabel(l.safetyTipsLabel),
          for (final (glyph, title, body) in tips) ...[
            _InfoCard(glyph: glyph, title: title, body: body),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          _SectionLabel(l.safetyProtectLabel),
          for (final (glyph, title, body) in protections) ...[
            _InfoCard(glyph: glyph, title: title, body: body, tint: AppColors.creamSurface, color: AppColors.navy),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          _SectionLabel(l.safetyReportLabel),
          Glass(
            radius: 20,
            shadow: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _MenuRow(label: l.safetyHowToReport, glyph: LucideGlyph.flag, onTap: onHowToReport),
                _MenuRow(label: l.safetyBlockedUsers, glyph: LucideGlyph.userX, onTap: onBlockedUsers),
                _MenuRow(label: l.safetyGuidelines, glyph: LucideGlyph.users, onTap: onGuidelines, last: true),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _Helplines(state: state, onCall: onCall, onRetry: onRetry),
        ],
      ),
    );
    return DilkiBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: MediaQuery.paddingOf(context).top),
          DilkiTopBar(
            title: l.safetyTitle,
            leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
          ),
          Expanded(
            child: ClipRect(
              child: UnderActionArea(
                actions: ActionArea(
                  children: [
                    DilkiButton(
                      label: l.safetyReportEmergency,
                      kind: DilkiButtonKind.destructive,
                      onPressed: onEmergency,
                    ),
                  ],
                ),
                builder: (context, endPadding) => content(endPadding),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Blue Tint card with the white blob and the 48 px shield, the H4 title and the notice.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 128),
      child: DecoratedBox(
        decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(20)),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The blob reaches 8 px past the card's right edge.
            const Positioned(right: -8, top: 20, child: SoftBlob(rx: 54, ry: 44, color: AppColors.white)),
            const Positioned(
              right: 22,
              top: 40,
              child: LucideIcon(LucideGlyph.shieldCheck, size: 48, color: AppColors.blue, strokeWidth: 2),
            ),
            Padding(
              // The text column is 220 wide from x 44 (`text(..., w=220)`).
              padding: const EdgeInsets.fromLTRB(20, 0, 342 - 20 - 220, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BaselineBox(
                    baseline: 38,
                    style: AppText.h4,
                    child: FText(l.safetyHeroTitle, style: AppText.h4),
                  ),
                  BaselineBox(
                    baseline: 4 + AppText.notice.baselineInLine,
                    style: AppText.notice,
                    child: FText(l.safetyHeroBody, style: AppText.notice),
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

/// `section_label()`: 14/600 Slate on the baseline 15 of a 28 px slot.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  static const _style = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20, color: AppColors.slate);

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: EdgeInsets.only(bottom: 28 - 15 - (_style.lineHeight - _style.baselineInLine)),
      child: BaselineBox(
        baseline: 15,
        style: _style,
        child: FText(text, style: _style),
      ),
    ),
  );
}

/// `info_card()`: a frosted card (no shadow), the 24 px icon on a 40 px disc, the 15/600 title
/// on the baseline 32 and the notice body from 40 px down, 14 px under it, at least 72 high.
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.glyph,
    required this.title,
    required this.body,
    this.tint = AppColors.blueTint,
    this.color = AppColors.blue,
  });

  final LucideGlyph glyph;
  final String title;
  final String body;
  final Color tint;
  final Color color;

  static const _title = FStyle(size: 15, weight: FontWeight.w600, lineHeight: 22);

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Glass(
          radius: 20,
          shadow: false,
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                    child: LucideIcon(glyph, color: color),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BaselineBox(
                        baseline: 32,
                        style: _title,
                        child: FText(title, style: _title),
                      ),
                      // The body's first line box starts 40 px below the card top.
                      Padding(
                        padding: EdgeInsets.only(top: 40 - (32 - _title.baselineInLine + _title.lineHeight)),
                        child: FText(body, style: AppText.notice),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// `menu_row()`: 56 high, the 24 px icon at 16, the 15/500 label at 52, the chevron, a 1 px divider.
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.label, required this.glyph, required this.onTap, this.last = false});

  final String label;
  final LucideGlyph glyph;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(52, 0, 44, 16),
              child: BaselineBox(
                baseline: 33,
                style: AppText.bodyMedium,
                child: FText(label, style: AppText.bodyMedium),
              ),
            ),
            Positioned(left: 16, top: 16, child: LucideIcon(glyph, color: AppColors.navy)),
            const Positioned(
              right: 16,
              top: 18,
              child: LucideIcon(LucideGlyph.chevronRight, size: 20, color: AppColors.tertiary),
            ),
            if (!last)
              const Positioned(
                left: 52,
                right: 16,
                bottom: 0,
                height: 1,
                child: ColoredBox(color: AppColors.cardBorder),
              ),
          ],
        ),
      ),
    ),
  );
}

/// The emergency section: the label with the country, the helplines card and the 18+ line;
/// placeholder bars while loading; an error or offline line with Try again.
class _Helplines extends StatelessWidget {
  const _Helplines({required this.state, required this.onCall, required this.onRetry});

  final SafetyState state;
  final ValueChanged<Helpline> onCall;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = this.state;
    final children = switch (state) {
      SafetyLoaded(:final resources, :final failure) => [
        if (failure != null && failure is! CancelledFailure) ...[
          FailureStateCard(title: l.safetyHelplinesError, failure: failure, onRetry: onRetry, compact: true),
          const SizedBox(height: 12),
        ],
        _SectionLabel(l.safetyEmergencyLabel(resources.region)),
        if (resources.helplines.isNotEmpty) ...[_HelplineCard(helplines: resources.helplines, onCall: onCall)],
        Padding(
          padding: EdgeInsets.only(top: resources.helplines.isEmpty ? 0 : 12),
          child: FText(switch (resources.note) {
            final note? => l.safetyAdultsOnlyWithNote(note),
            null => l.safetyAdultsOnly,
          }, style: AppText.notice),
        ),
      ],
      SafetyLoading() => [
        _SectionLabel(l.safetyEmergencyLabelPlain),
        Semantics(
          label: l.safetyHelplinesLoading,
          child: const Glass(
            radius: 20,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Skeleton(height: 16)),
                  Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Skeleton(height: 16)),
                ],
              ),
            ),
          ),
        ),
      ],
      SafetyFailed(:final offline, :final failure) => [
        _SectionLabel(l.safetyEmergencyLabelPlain),
        FailureStateCard(
          title: l.safetyHelplinesError,
          failure: failure ?? (offline ? const NetworkFailure() : null),
          onRetry: onRetry,
          retryLabel: l.safetyRetry,
          compact: true,
        ),
      ],
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}

/// `kv_card(rowh=32)` of the helplines: the label (Body, Slate) and the number (15/500 Navy),
/// each row a tap target that dials the number.
class _HelplineCard extends StatelessWidget {
  const _HelplineCard({required this.helplines, required this.onCall});

  final List<Helpline> helplines;
  final ValueChanged<Helpline> onCall;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Glass(
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, h) in helplines.indexed)
            Semantics(
              button: true,
              label: l.safetyCallHelpline(h.label, h.number),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onCall(h),
                // The first and last rows take the card's 16 px padding into their tap area.
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, i == 0 ? 16 : 0, 16, i == helplines.length - 1 ? 16 : 0),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 32),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: BaselineBox(
                            baseline: 21,
                            style: AppText.body,
                            child: FText(h.label, style: AppText.body),
                          ),
                        ),
                        const SizedBox(width: 16),
                        BaselineBox(
                          baseline: 21,
                          style: AppText.bodyMedium,
                          child: FText(h.number, style: AppText.bodyMedium, align: TextAlign.end),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The Emergency-Dialog: call the emergency number first (when the country has one), then
/// report to Dilki's support page (when the config has it), or cancel.
class EmergencyDialog extends StatelessWidget {
  const EmergencyDialog({
    super.key,
    required this.emergency,
    required this.onCall,
    required this.onReport,
    required this.onCancel,
  });

  /// The number to call; null when the helplines are not loaded or have no emergency number.
  final Helpline? emergency;
  final VoidCallback onCall;

  /// Null hides "Report to Dilki" (no support link in the config).
  final VoidCallback? onReport;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final emergency = this.emergency;
    final onReport = this.onReport;
    return DilkiDialog(
      icon: LucideGlyph.alertTriangle,
      iconColor: AppColors.error,
      iconBackground: AppColors.coralTint,
      title: l.safetyDangerTitle,
      body: emergency == null ? l.safetyDangerBodyNoNumber : l.safetyDangerBody(emergency.number),
      actions: [
        if (emergency != null)
          DilkiButton(
            label: l.safetyCallNumber(emergency.number),
            kind: DilkiButtonKind.destructive,
            onPressed: onCall,
          ),
        if (onReport != null)
          DilkiButton(label: l.safetyReportToDilki, kind: DilkiButtonKind.secondary, onPressed: onReport),
        DilkiButton(label: l.safetyCancel, kind: DilkiButtonKind.ghost, onPressed: onCancel),
      ],
    );
  }
}
