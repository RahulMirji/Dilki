import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/host_ops/widgets/host_switch.dart';
import 'package:frndu_mobile/features/hosts/widgets/host_bits.dart';
import 'package:frndu_mobile/features/settings/notifications/data/notification_prefs_repository.dart';
import 'package:frndu_mobile/features/settings/notifications/notification_prefs_controller.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:frndu_mobile/shared/widgets/feedback/spinner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/layout/empty_state.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';
import 'package:intl/intl.dart';

/// 60 Notification Preferences (`s60()` in the design generator), drawn from one state: the OS
/// permission banner, one switch card per group (with the presence frequency tabs under the
/// favourite hosts), the quiet hours row, and the loading and error states.
class NotificationPrefsView extends StatelessWidget {
  const NotificationPrefsView({
    super.key,
    required this.state,
    required this.osNotificationsOff,
    required this.online,
    required this.toast,
    required this.onBack,
    required this.onOpenSettings,
    required this.onToggle,
    required this.onFrequency,
    required this.onQuietHours,
    required this.onRetry,
  });

  final NotifPrefsState state;
  final bool osNotificationsOff;
  final bool online;

  /// The save-failed toast, shown above the bottom edge while set.
  final String? toast;
  final VoidCallback onBack;
  final VoidCallback onOpenSettings;
  final void Function(NotifCategoryKey key, bool enabled) onToggle;
  final ValueChanged<PresenceFrequency> onFrequency;
  final VoidCallback onQuietHours;
  final VoidCallback onRetry;

  static const _contentTop = 103.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final toast = this.toast;
    return FrnduBackground(
      child: Stack(
        children: [
          Positioned.fill(
            top: _contentTop,
            child: ClipRect(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + insets.bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (osNotificationsOff) ...[
                      PersistentBanner(
                        message: l.notifPrefsOsOff,
                        variant: BannerVariant.warning,
                        glyph: LucideGlyph.bellOff,
                        actionLabel: l.notifPrefsOpenSettings,
                        onAction: onOpenSettings,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (!online && state is NotifPrefsLoaded) ...[
                      PersistentBanner(message: l.notifPrefsOffline, variant: BannerVariant.offline),
                      const SizedBox(height: 16),
                    ],
                    ...switch (state) {
                      NotifPrefsLoading() => [Semantics(label: l.notifPrefsLoading, child: const _LoadingCards())],
                      NotifPrefsFailed(:final failure) => [_Failed(failure: failure, onRetry: onRetry)],
                      final NotifPrefsLoaded s => _content(context, l, s),
                    },
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: insets.top,
            child: FrnduTopBar(
              title: l.notifPrefsTitle,
              leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
            ),
          ),
          if (toast != null)
            Positioned(
              left: 24,
              right: 24,
              // `toast(738)`: 24 px above the home indicator inset.
              bottom: insets.bottom + 24,
              child: Semantics(
                liveRegion: true,
                child: FrnduToast(message: toast, glyph: LucideGlyph.alertCircle),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _content(BuildContext context, AppLocalizations l, NotifPrefsLoaded s) {
    final prefs = s.prefs;
    final out = <Widget>[];
    for (final group in prefs.groups) {
      out
        ..add(_SectionLabel(_groupTitle(l, group.kind)))
        ..add(
          Glass(
            radius: 20,
            shadow: false,
            child: Column(
              children: [
                for (final (i, c) in group.categories.indexed)
                  _SwitchRow(
                    label: _label(l, c.key),
                    sub: _sub(l, c),
                    on: c.enabled,
                    locked: c.lock != null,
                    saving: s.saving.contains(c.key),
                    divider: i < group.categories.length - 1,
                    lockedLabel: l.notifPrefsLocked,
                    savingLabel: l.notifPrefsSaving,
                    onChanged: online ? (v) => onToggle(c.key, v) : null,
                  ),
              ],
            ),
          ),
        );
      final frequency = prefs.presenceFrequency;
      final presence = prefs.category(NotifCategoryKey.presence);
      if (group.categories.contains(presence) && presence!.enabled && frequency != null) {
        out
          ..add(const SizedBox(height: 12))
          ..add(
            IgnorePointer(
              ignoring: !online || s.savingFrequency,
              child: SegmentedTabs<PresenceFrequency>(
                items: [
                  (PresenceFrequency.all, l.notifPrefsFreqAll),
                  (PresenceFrequency.maxOnePerDay, l.notifPrefsFreqDaily),
                ],
                selected: frequency,
                onSelect: onFrequency,
              ),
            ),
          );
      }
      out.add(const SizedBox(height: 24));
    }
    final quiet = prefs.quietHours;
    final time = DateFormat.Hm(Localizations.localeOf(context).toLanguageTag());
    String show(String hhmm) {
      final [h, m] = hhmm.split(':');
      return time.format(DateTime(2000, 1, 1, int.parse(h), int.parse(m)));
    }

    out
      ..add(_SectionLabel(l.notifPrefsQuietSection))
      ..add(
        _QuietRow(
          title: l.notifPrefsQuietRow,
          sub: quiet == null ? l.notifPrefsQuietOff : l.notifPrefsQuietOn(show(quiet.from), show(quiet.to)),
          onTap: online ? onQuietHours : null,
        ),
      );
    return out;
  }

  static String _groupTitle(AppLocalizations l, NotifGroupKind kind) => switch (kind) {
    NotifGroupKind.favouriteHosts => l.notifPrefsGroupFavourites,
    NotifGroupKind.hostAlerts => l.notifPrefsGroupHost,
    NotifGroupKind.other => l.notifPrefsGroupOther,
  };

  static String _label(AppLocalizations l, NotifCategoryKey key) => switch (key) {
    NotifCategoryKey.presence => l.notifPrefsPresence,
    NotifCategoryKey.incomingCalls => l.notifPrefsIncomingCalls,
    NotifCategoryKey.chatMessages => l.notifPrefsChatMessages,
    NotifCategoryKey.chatRequests => l.notifPrefsChatRequests,
    NotifCategoryKey.payoutsKyc => l.notifPrefsPayoutsKyc,
    NotifCategoryKey.offers => l.notifPrefsOffers,
    NotifCategoryKey.payments => l.notifPrefsPayments,
    NotifCategoryKey.accountSafety => l.notifPrefsAccountSafety,
  };

  static String? _sub(AppLocalizations l, NotifCategory c) => switch (c.lock) {
    NotifLock.online => l.notifPrefsLockOnline,
    NotifLock.security => l.notifPrefsLockSecurity,
    null => c.key == NotifCategoryKey.presence ? l.notifPrefsPresenceSub : null,
  };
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
      // The 28 px slot ends 28 - 15 px under the baseline; the line box ends lineHeight - baselineInLine under it.
      padding: EdgeInsets.only(bottom: 28 - 15 - (_style.lineHeight - _style.baselineInLine)),
      child: BaselineBox(
        baseline: 15,
        style: _style,
        child: FText(text, style: _style),
      ),
    ),
  );
}

/// A `switch_rows()` row: label (15/500, Disabled Text when locked) on the baseline 28 with a
/// 12/500 Slate line on 50 (72 high), or the label alone on 33 (56 high); the switch 16 px from
/// the right edge, the 18 px lock 28 px before it, and a 1 px divider inset 16.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.sub,
    required this.on,
    required this.locked,
    required this.saving,
    required this.divider,
    required this.lockedLabel,
    required this.savingLabel,
    required this.onChanged,
  });

  final String label;
  final String? sub;
  final bool on;
  final bool locked;
  final bool saving;
  final bool divider;
  final String lockedLabel;
  final String savingLabel;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final sub = this.sub;
    const labelStyle = AppText.bodyMedium;
    const subStyle = AppText.caption;
    final labelBaseline = sub == null ? 33.0 : 28.0;
    final labelEnd = labelBaseline - labelStyle.baselineInLine + labelStyle.lineHeight;
    final bottom = sub == null
        ? 56 - labelEnd
        : 72 - (labelEnd + (50 - labelEnd) - subStyle.baselineInLine + subStyle.lineHeight);
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 12),
          child: Row(
            children: [
              Expanded(
                // The switch carries the label and the line for screen readers.
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BaselineBox(
                        baseline: labelBaseline,
                        style: labelStyle,
                        child: FText(label, style: labelStyle, color: locked ? AppColors.disabledText : null),
                      ),
                      if (sub != null)
                        BaselineBox(
                          baseline: 50 - labelEnd,
                          style: subStyle,
                          child: FText(sub, style: subStyle),
                        ),
                      SizedBox(height: bottom),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (saving)
                Semantics(
                  liveRegion: true,
                  label: savingLabel,
                  child: const SizedBox.square(
                    dimension: 18,
                    child: Center(child: FrnduSpinner(color: AppColors.blue, radius: 7)),
                  ),
                )
              else if (locked)
                Semantics(
                  label: lockedLabel,
                  child: const LucideIcon(LucideGlyph.lock, size: 18, color: AppColors.tertiary),
                ),
              if (saving || locked) const SizedBox(width: 6),
              HostSwitch(
                on: on,
                label: sub == null ? label : '$label, $sub',
                disabled: locked,
                onChanged: saving ? null : onChanged,
              ),
            ],
          ),
        ),
        if (divider)
          const Positioned(left: 16, right: 16, bottom: 0, height: 1, child: ColoredBox(color: AppColors.cardBorder)),
      ],
    );
  }
}

/// The quiet hours card (72 high): title on the baseline 30, the hours on 52, the chevron.
class _QuietRow extends StatelessWidget {
  const _QuietRow({required this.title, required this.sub, required this.onTap});

  final String title;
  final String sub;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const titleStyle = AppText.bodyMedium;
    const subStyle = AppText.caption;
    final titleEnd = 30 - titleStyle.baselineInLine + titleStyle.lineHeight;
    final subEnd = titleEnd + (52 - titleEnd) - subStyle.baselineInLine + subStyle.lineHeight;
    return Tap(
      label: '$title, $sub',
      onTap: onTap,
      child: Glass(
        radius: 20,
        shadow: false,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BaselineBox(
                      baseline: 30,
                      style: titleStyle,
                      child: FText(title, style: titleStyle),
                    ),
                    BaselineBox(
                      baseline: 52 - titleEnd,
                      style: subStyle,
                      child: FText(sub, style: subStyle),
                    ),
                    SizedBox(height: 72 - subEnd),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const LucideIcon(LucideGlyph.chevronRight, size: 20, color: AppColors.tertiary),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingCards extends StatelessWidget {
  const _LoadingCards();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Skeleton(width: 120, height: 14),
      SizedBox(height: 14),
      Skeleton(height: 72, radius: 20),
      SizedBox(height: 24),
      Skeleton(width: 80, height: 14),
      SizedBox(height: 14),
      Skeleton(height: 240, radius: 20),
      SizedBox(height: 24),
      Skeleton(width: 100, height: 14),
      SizedBox(height: 14),
      Skeleton(height: 72, radius: 20),
    ],
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.failure, required this.onRetry});

  final AppFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final offline = failure is NetworkFailure;
    return Padding(
      padding: const EdgeInsets.only(top: 140),
      child: Semantics(
        liveRegion: true,
        child: EmptyState(
          glyph: offline ? LucideGlyph.wifiOff : LucideGlyph.cloudOff,
          title: offline ? l.notifPrefsOfflineTitle : l.notifPrefsErrorTitle,
          body: offline ? l.notifPrefsOfflineBody : l.notifPrefsErrorBody,
          actionGap: 14,
          actions: [
            Center(
              child: SizedBox(
                width: 196,
                child: FrnduButton(label: l.notifPrefsRetry, kind: FrnduButtonKind.secondary, onPressed: onRetry),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
