import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/account/restricted/account_restricted_controller.dart';
import 'package:dilki_mobile/features/account/restricted/data/restriction.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/art/icon_hero.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/under_action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/kv_card.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/pill.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// The countdown pill of a suspension: days and hours, then hours on the last day, then
/// minutes (rounded up) in the last hour. Null once the suspension has run out.
String? restrictionTimeLeft(AppLocalizations l, Duration left) {
  if (left <= Duration.zero) return null;
  final days = left.inDays;
  final hours = left.inHours % 24;
  if (days > 0) return l.restrictedTimeLeftDays(days, hours);
  if (hours > 0) return l.restrictedTimeLeftHours(hours);
  return l.restrictedTimeLeftMinutes((left.inSeconds / 60).ceil());
}

/// 56 Account Restricted, drawn from its state (see `AccountRestrictedScreen` for the
/// wiring). Positions follow `s56()` of the design generator: the hero disc 93 px under the
/// safe area, the actions at the bottom; the content scrolls on short screens.
class AccountRestrictedView extends StatelessWidget {
  const AccountRestrictedView({
    super.key,
    required this.state,
    required this.now,
    required this.onSupport,
    required this.onGuidelines,
    required this.onLogOut,
    required this.onRetry,
  });

  final RestrictedState state;

  /// The time the countdown is measured from.
  final DateTime now;

  /// Opens the support page; null hides Contact Support (the config has no support link).
  final VoidCallback? onSupport;
  final VoidCallback onGuidelines;
  final VoidCallback onLogOut;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = state;
    return DilkiBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: MediaQuery.paddingOf(context).top),
          // The content runs on behind the actions to the bottom edge, ending 24 px above them.
          Expanded(
            child: UnderActionArea(
              gap: 0,
              actions: ActionArea(
                children: switch (s) {
                  RestrictedReady() => [
                    if (onSupport != null) DilkiButton(label: l.restrictedContactSupport, onPressed: onSupport),
                    LinkRow(label: l.restrictedGuidelines, onTap: onGuidelines),
                    LinkRow(label: l.restrictedLogOut, onTap: onLogOut),
                  ],
                  RestrictedError() => [LinkRow(label: l.restrictedLogOut, onTap: onLogOut)],
                },
              ),
              builder: (context, endPadding) => s is RestrictedError
                  ? Padding(
                      padding: EdgeInsets.only(bottom: endPadding),
                      child: FailureStateRegion(
                        child: FailureStateCard(
                          title: l.genericError,
                          failure: s.failure,
                          onRetry: onRetry,
                          retryLabel: l.restrictedRetry,
                          busy: s.busy,
                        ),
                      ),
                    )
                  : NavigationScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(24, 93, 24, 24 + endPadding),
                      child: switch (s) {
                        RestrictedReady(:final restriction) => _Details(restriction: restriction, now: now),
                        RestrictedError(:final failure, :final busy) => FailureStateCard(
                          title: l.genericError,
                          failure: failure,
                          onRetry: onRetry,
                          retryLabel: l.restrictedRetry,
                          busy: busy,
                        ),
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.restriction, required this.now});

  final Restriction restriction;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final date = DateFormat('d MMM y', Localizations.localeOf(context).toLanguageTag());
    final r = restriction;
    final until = r.suspendedUntil;
    final banned = r.kind == RestrictionKind.banned;
    final left = until == null ? null : restrictionTimeLeft(l, until.difference(now));
    final reason = switch (r.reason) {
      RestrictionReason.inappropriateContent => l.restrictedReasonInappropriateContent,
      RestrictionReason.harassment => l.restrictedReasonHarassment,
      RestrictionReason.fraud => l.restrictedReasonFraud,
      RestrictionReason.impersonation => l.restrictedReasonImpersonation,
    };
    final info = switch (r.kind) {
      RestrictionKind.suspended => l.restrictedSuspendedInfo,
      RestrictionKind.suspendedHost => l.restrictedSuspendedHostInfo,
      RestrictionKind.banned => l.restrictedBannedInfo,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: IconHero(
            glyph: LucideGlyph.shieldAlert,
            color: banned ? AppColors.error : AppColors.warning,
            background: banned ? AppColors.coralTint : AppColors.creamSurface,
          ),
        ),
        const SizedBox(height: 32),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: FText(
              until == null ? l.restrictedBannedTitle : l.restrictedSuspendedTitle(date.format(until.toLocal())),
              style: AppText.h2,
              align: TextAlign.center,
            ),
          ),
        ),
        if (left != null) ...[
          const SizedBox(height: 8),
          Center(
            child: DilkiPill(
              label: left,
              background: AppColors.creamSurface,
              foreground: AppColors.navy,
              glyph: LucideGlyph.clock,
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 16),
        KvCard(
          rowHeight: 30,
          rows: [
            KvRow(l.restrictedReasonLabel, reason),
            KvRow(l.restrictedReferenceLabel, r.referenceId),
            KvRow(l.restrictedDateLabel, date.format(r.restrictedAt.toLocal())),
          ],
        ),
        const SizedBox(height: 16),
        FText(info, style: AppText.body),
      ],
    );
  }
}
