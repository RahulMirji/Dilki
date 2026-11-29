import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/host_dashboard_theme.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:dilki_mobile/features/host_ops/host_ops_format.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/host_dashboard_art.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/adaptive_scroll_body.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Native reconstruction of the approved 28 Nov host dashboard reference.
/// The shell owns navigation; the controller owns all availability and readiness decisions.
class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.state,
    required this.name,
    required this.avatar,
    required this.initial,
    required this.deviceOnline,
    required this.onAvatar,
    required this.onMaster,
    required this.onChannel,
    required this.onRetry,
    this.date,
    this.scrollController,
  });

  static const onlineFillKey = ValueKey('dashboard-online-fill');
  static const headphonesMotionKey = ValueKey('dashboard-headphones-motion');
  static const preferencesHeadingKey = ValueKey('dashboard-preferences-heading');
  static const preferencesPanelKey = ValueKey('dashboard-preferences-panel');

  final DashboardState state;
  final String? name;
  final ImageProvider? avatar;
  final String? initial;
  final bool deviceOnline;
  final VoidCallback onAvatar;
  final ValueChanged<bool> onMaster;
  final void Function(HostChannel channel, bool on) onChannel;
  final VoidCallback onRetry;
  final DateTime? date;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final loaded = state is DashboardLoaded ? state as DashboardLoaded : null;
    return CustomPaint(
      painter: const _DashboardBackground(),
      child: SafeArea(
        bottom: false,
        child: AdaptiveScrollBody(
          controller: scrollController,
          mainAxisAlignment: loaded == null ? MainAxisAlignment.start : MainAxisAlignment.spaceBetween,
          padding: EdgeInsets.fromLTRB(
            16,
            2,
            16,
            DilkiBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom) + 16,
          ),
          children: [
            _Header(name: name, avatar: avatar, initial: initial, onAvatar: onAvatar),
            if (loaded != null) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ..._banners(l, loaded),
                  _AvailabilityCard(
                    key: const ValueKey('host-availability-card'),
                    state: loaded,
                    deviceOnline: deviceOnline,
                    onChanged: onMaster,
                    onRetry: onRetry,
                  ),
                ],
              ),
              _PreferencesCard(state: loaded, deviceOnline: deviceOnline, onChanged: onChannel),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TodayHeading(date: date),
                  const SizedBox(height: 12),
                  _Metrics(state: loaded, onRetry: onRetry),
                ],
              ),
            ] else if (state is DashboardFailed)
              _Surface(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FText(l.dashErrorTitle, style: HostDashboardText.preferences),
                      const SizedBox(height: 8),
                      FText(l.dashErrorBody, style: AppText.body),
                      const SizedBox(height: 20),
                      DilkiButton(label: l.dashRetry, kind: DilkiButtonKind.secondary, onPressed: onRetry),
                    ],
                  ),
                ),
              )
            else ...[
              const _Surface(
                child: SizedBox(height: 160, child: Center(child: Skeleton(width: 190, height: 28))),
              ),
              const _Surface(
                child: SizedBox(height: 178, child: Center(child: Skeleton(width: 220, height: 20))),
              ),
              _TodayHeading(date: date),
              const Row(
                children: [
                  Expanded(child: Skeleton(height: 78, radius: 22)),
                  SizedBox(width: 10),
                  Expanded(child: Skeleton(height: 78, radius: 22)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _banners(AppLocalizations l, DashboardLoaded s) {
    final a = s.availability;
    final items = <Widget>[
      if (s.saveFailed) PersistentBanner(message: l.dashSaveError, variant: BannerVariant.error),
      if (s.saveErrorCode == 'HOST_CHANNEL_REQUIRED')
        PersistentBanner(message: l.dashChannelsHint, variant: BannerVariant.warning),
      if (!a.onlineElsewhere && s.saveErrorCode == 'HOST_ONLINE_ON_ANOTHER_DEVICE')
        PersistentBanner(message: l.dashElsewhereBody, variant: BannerVariant.warning),
      if (!deviceOnline) PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
      if (s.notice != null && !a.online)
        PersistentBanner(message: l.dashAutoOffline(s.notice!.missedCalls), variant: BannerVariant.warning),
    ];
    return [for (final item in items) Padding(padding: const EdgeInsets.only(bottom: 12), child: item)];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.avatar, required this.initial, required this.onAvatar});
  final String? name;
  final ImageProvider? avatar;
  final String? initial;
  final VoidCallback onAvatar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: l.dashMenu,
              onTap: onAvatar,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onAvatar,
                behavior: HitTestBehavior.opaque,
                child: DilkiAvatar(size: 48, image: avatar, initial: initial),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (name != null)
                    FText(
                      l.dashGreeting(name!),
                      style: HostDashboardText.greeting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  else
                    const Skeleton(width: 150, height: 24),
                  const SizedBox(height: 1),
                  FText(l.dashWelcomeBack, style: HostDashboardText.welcome),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Decorative until the notification inbox exists; no invented unread badge or dead action.
            const ExcludeSemantics(
              child: SizedBox(
                width: 36,
                height: 44,
                child: Center(
                  child: LucideIcon(LucideGlyph.bell, size: 28, strokeWidth: 1.7, color: HostDashboardColors.ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvailabilityCard extends StatefulWidget {
  const _AvailabilityCard({
    super.key,
    required this.state,
    required this.deviceOnline,
    required this.onChanged,
    required this.onRetry,
  });
  final DashboardLoaded state;
  final bool deviceOnline;
  final ValueChanged<bool> onChanged;
  final VoidCallback onRetry;

  @override
  State<_AvailabilityCard> createState() => _AvailabilityCardState();
}

class _AvailabilityCardState extends State<_AvailabilityCard> with TickerProviderStateMixin {
  static bool _confirmedOnline(_AvailabilityCard card) =>
      card.state.availability.online &&
      card.state.availability.ownedByThisDevice &&
      card.deviceOnline &&
      !card.state.connectionUncertain;

  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    reverseDuration: const Duration(milliseconds: 350),
    value: _confirmedOnline(widget) ? 1 : 0,
  );
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 1,
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _fill.value = _confirmedOnline(widget) ? 1 : 0;
      _ring.value = 1;
    }
  }

  @override
  void didUpdateWidget(_AvailabilityCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final online = _confirmedOnline(widget);
    if (_confirmedOnline(oldWidget) != online) {
      if (_reduceMotion) {
        _fill.value = online ? 1 : 0;
      } else if (online) {
        unawaited(_fill.forward());
      } else {
        unawaited(_fill.reverse());
      }
    }
    if (!online) {
      _ring.value = 1;
    } else if (!oldWidget.state.availability.online && !_reduceMotion) {
      // One gentle ring after confirmed entry, never on heartbeats or reconnects.
      unawaited(_ring.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = widget.state;
    final deviceOnline = widget.deviceOnline;
    final a = state.availability;
    final pending = state.pendingOnline;
    final connected = deviceOnline && !state.connectionUncertain;
    final title = pending == true
        ? l.dashConnectingTitle
        : pending == false
        ? l.dashDisconnectingTitle
        : a.onlineElsewhere
        ? l.dashElsewhereTitle
        : !connected
        ? l.dashReconnectingTitle
        : a.onCall
        ? l.dashOnCallTitle
        : a.online
        ? l.dashOnlineTitle
        : l.dashOfflineTitle;
    final body = a.onlineElsewhere
        ? l.dashElsewhereBody
        : !connected
        ? l.dashReconnectingBody
        : a.onCall
        ? l.dashOnCallCaption
        : a.online
        ? l.dashOnlineCaption
        : l.dashOfflineCaption;
    final action = pending == true
        ? l.dashConnectingTitle
        : pending == false
        ? l.dashDisconnectingTitle
        : state.connectionUncertain && deviceOnline
        ? l.dashRetry
        : a.online
        ? l.dashGoOffline
        : l.dashGoOnline;
    final disabled = state.saving || a.onCall || a.onlineElsewhere || (!deviceOnline && !a.online);
    final onTap = disabled
        ? null
        : state.connectionUncertain && deviceOnline
        ? widget.onRetry
        : () => widget.onChanged(!a.online);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [HostDashboardColors.blueLight, HostDashboardColors.heroBlue, HostDashboardColors.heroDeep],
            stops: [0, 0.5, 1],
          ),
        ),
        child: CustomPaint(
          painter: const _AvailabilityWave(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 330;
              return Stack(
                children: [
                  Positioned(
                    right: compact ? 6 : 10,
                    top: 8,
                    child: ExcludeSemantics(
                      child: AnimatedBuilder(
                        animation: _ring,
                        child: Image.asset(
                          HostDashboardArt.headphones,
                          width: compact ? 78 : 100,
                          height: compact ? 78 : 100,
                        ),
                        builder: (context, child) {
                          final t = _ring.value;
                          final envelope = math.sin(math.pi * t) * (1 - t);
                          final wave = math.sin(t * math.pi * 10) * envelope;
                          return Transform.rotate(
                            key: DashboardView.headphonesMotionKey,
                            angle: wave * 0.055,
                            child: Transform.translate(offset: Offset(wave * 1.8, -envelope * 0.8), child: child),
                          );
                        },
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(right: compact ? 42 : 65),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: a.online && !a.onlineElsewhere
                                      ? AppColors.success
                                      : HostDashboardColors.mutedDot,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(child: FText(l.dashHostAvailability, style: HostDashboardText.eyebrow)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: EdgeInsets.only(right: compact ? 32 : 64),
                          child: Semantics(
                            liveRegion: true,
                            child: FText(title, style: HostDashboardText.availability),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.only(right: compact ? 0 : 56),
                          child: FText(body, style: HostDashboardText.availabilityBody),
                        ),
                        const SizedBox(height: 10),
                        Semantics(
                          button: true,
                          enabled: !disabled,
                          toggled: a.online,
                          label: l.dashMasterSwitch,
                          onTap: onTap,
                          excludeSemantics: true,
                          child: GestureDetector(
                            onTap: onTap,
                            behavior: HitTestBehavior.opaque,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Center(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(30),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          HostDashboardColors.white,
                                          HostDashboardColors.lavender.withValues(alpha: 0.94),
                                        ],
                                      ),
                                    ),
                                    child: AnimatedBuilder(
                                      animation: _fill,
                                      builder: (context, _) {
                                        final progress = Curves.easeInOutCubic.transform(_fill.value);
                                        final color = Color.lerp(
                                          HostDashboardColors.blue,
                                          HostDashboardColors.onlineInk,
                                          progress,
                                        )!;
                                        return Stack(
                                          children: [
                                            Positioned.fill(
                                              child: ExcludeSemantics(
                                                child: Align(
                                                  alignment: AlignmentDirectional.centerStart,
                                                  child: FractionallySizedBox(
                                                    key: DashboardView.onlineFillKey,
                                                    widthFactor: progress,
                                                    heightFactor: 1,
                                                    child: const DecoratedBox(
                                                      decoration: BoxDecoration(
                                                        gradient: LinearGradient(
                                                          begin: Alignment.topCenter,
                                                          end: Alignment.bottomCenter,
                                                          colors: [
                                                            HostDashboardColors.onlineLight,
                                                            HostDashboardColors.onlineGreen,
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Container(
                                              width: double.infinity,
                                              constraints: const BoxConstraints(minHeight: 36),
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                              foregroundDecoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(30),
                                                border: Border.all(
                                                  color: HostDashboardColors.white.withValues(alpha: 0.9),
                                                ),
                                              ),
                                              child: Opacity(
                                                opacity: disabled ? 0.65 : 1,
                                                child: Row(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Flexible(
                                                      child: FText(
                                                        action,
                                                        style: HostDashboardText.action,
                                                        color: color,
                                                        align: TextAlign.center,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    LucideIcon(
                                                      a.online ? LucideGlyph.arrowLeft : LucideGlyph.arrowRight,
                                                      size: 20,
                                                      color: color,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard({required this.state, required this.deviceOnline, required this.onChanged});
  final DashboardLoaded state;
  final bool deviceOnline;
  final void Function(HostChannel, bool) onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = state.availability;
    final disabled = state.saving || !deviceOnline || state.connectionUncertain || a.onlineElsewhere;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7),
          child: Row(
            key: DashboardView.preferencesHeadingKey,
            children: [
              Container(
                width: 33,
                height: 33,
                decoration: BoxDecoration(color: HostDashboardColors.lavender, borderRadius: BorderRadius.circular(10)),
                child: const Center(
                  child: LucideIcon(LucideGlyph.slidersHorizontal, size: 21, color: HostDashboardColors.blue),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  header: true,
                  child: FText(l.dashCallPreferences, style: HostDashboardText.preferences),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _Surface(
          key: DashboardView.preferencesPanelKey,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                _PreferenceRow(
                  glyph: LucideGlyph.phone,
                  title: l.dashVoiceCalls,
                  on: a.voice,
                  disabled: disabled,
                  onChanged: (value) => onChanged(HostChannel.voice, value),
                ),
                const SizedBox(
                  height: 1,
                  width: double.infinity,
                  child: ColoredBox(color: HostDashboardColors.divider),
                ),
                _PreferenceRow(
                  glyph: LucideGlyph.video,
                  title: l.dashVideoCalls,
                  on: a.video,
                  disabled: disabled,
                  onChanged: (value) => onChanged(HostChannel.video, value),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({
    required this.glyph,
    required this.title,
    required this.on,
    required this.disabled,
    required this.onChanged,
  });
  final LucideGlyph glyph;
  final String title;
  final bool on;
  final bool disabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: HostDashboardColors.iconTile, borderRadius: BorderRadius.circular(12)),
          child: Center(child: LucideIcon(glyph, size: 23, color: HostDashboardColors.blue, strokeWidth: 1.8)),
        ),
        const SizedBox(width: 16),
        Expanded(child: FText(title, style: HostDashboardText.preferenceTitle)),
        const SizedBox(width: 10),
        Semantics(
          toggled: on,
          enabled: !disabled,
          label: title,
          onTap: disabled ? null : () => onChanged(!on),
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: disabled ? null : () => onChanged(!on),
            child: SizedBox(
              width: 50,
              height: 48,
              child: Center(
                child: Opacity(
                  opacity: disabled ? 0.5 : 1,
                  child: Container(
                    width: 48,
                    height: 26,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: on
                          ? const LinearGradient(colors: [HostDashboardColors.heroBlue, HostDashboardColors.blue])
                          : null,
                      color: on ? null : AppColors.disabledButton,
                    ),
                    child: Align(
                      alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: HostDashboardColors.white,
                          boxShadow: [
                            BoxShadow(
                              color: HostDashboardColors.ink.withValues(alpha: 0.1),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _TodayHeading extends StatelessWidget {
  const _TodayHeading({required this.date});
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: FText(l.dashToday, style: HostDashboardText.today)),
          ),
          if (date != null) ...[
            const LucideIcon(LucideGlyph.calendar, size: 16, color: HostDashboardColors.ink, strokeWidth: 1.7),
            const SizedBox(width: 6),
            FText(DateFormat.MMMd(l.localeName).format(date!), style: HostDashboardText.date),
          ],
        ],
      ),
    );
  }
}

class _Metrics extends StatelessWidget {
  const _Metrics({required this.state, required this.onRetry});
  final DashboardLoaded state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final stats = state.stats;
    final available = stats != null && stats.available && !state.statsFailed;
    final number = NumberFormat.decimalPattern(l.localeName);
    final values = <(LucideGlyph, String, String, bool)>[
      (
        LucideGlyph.gem,
        available ? number.format(stats.diamonds) : l.dashMetricUnavailable,
        l.dashDiamondsEarned,
        true,
      ),
      (
        LucideGlyph.phone,
        available ? number.format(stats.callsCompleted) : l.dashMetricUnavailable,
        l.dashCallsCompleted,
        false,
      ),
      (
        LucideGlyph.clock,
        available ? hostDuration(l, stats.talkSeconds) : l.dashMetricUnavailable,
        l.dashTalkTime,
        false,
      ),
      (
        LucideGlyph.phoneOff,
        available ? number.format(stats.missedCalls) : l.dashMetricUnavailable,
        l.dashMissedCalls,
        false,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final singleColumn = MediaQuery.textScalerOf(context).scale(14) > 20;
            final width = singleColumn ? constraints.maxWidth : (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (glyph, value, label, accent) in values)
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      glyph: glyph,
                      value: value,
                      label: label,
                      accent: accent,
                      loading: stats == null && !state.statsFailed,
                      color: glyph == LucideGlyph.phoneOff
                          ? HostDashboardColors.missed
                          : glyph == LucideGlyph.clock
                          ? HostDashboardColors.slate
                          : HostDashboardColors.blue,
                    ),
                  ),
              ],
            );
          },
        ),
        if (state.statsFailed) ...[
          const SizedBox(height: 12),
          PersistentBanner(message: l.dashStatsError, variant: BannerVariant.error),
          const SizedBox(height: 8),
          DilkiButton(label: l.dashRetry, kind: DilkiButtonKind.secondary, onPressed: onRetry),
        ] else if (stats != null && !stats.available) ...[
          const SizedBox(height: 12),
          FText(l.dashMetricsUnavailableBody, style: HostDashboardText.preferenceBody),
        ] else if (available &&
            stats.diamonds == 0 &&
            stats.callsCompleted == 0 &&
            stats.talkSeconds == 0 &&
            stats.missedCalls == 0) ...[
          const SizedBox(height: 12),
          FText(l.dashNoActivity, style: HostDashboardText.preferenceBody),
        ],
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.glyph,
    required this.value,
    required this.label,
    required this.accent,
    required this.loading,
    required this.color,
  });
  final LucideGlyph glyph;
  final String value;
  final String label;
  final bool accent;
  final bool loading;
  final Color color;

  @override
  Widget build(BuildContext context) => _Surface(
    accent: accent,
    child: CustomPaint(
      painter: accent ? const _MetricRays() : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                LucideIcon(glyph, size: 22, color: color, strokeWidth: 1.8),
                const SizedBox(width: 10),
                Expanded(
                  child: loading ? const Skeleton(width: 46, height: 25) : FText(value, style: HostDashboardText.value),
                ),
              ],
            ),
            const SizedBox(height: 4),
            FText(label, style: HostDashboardText.metric),
          ],
        ),
      ),
    ),
  );
}

class _Surface extends StatelessWidget {
  const _Surface({super.key, required this.child, this.accent = false});
  final Widget child;
  final bool accent;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: accent
            ? [HostDashboardColors.white.withValues(alpha: 0.9), HostDashboardColors.lavender.withValues(alpha: 0.92)]
            : [HostDashboardColors.white.withValues(alpha: 0.8), HostDashboardColors.white.withValues(alpha: 0.65)],
      ),
      border: Border.all(color: HostDashboardColors.white.withValues(alpha: 0.9)),
      boxShadow: [
        BoxShadow(color: HostDashboardColors.ink.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 7)),
      ],
    ),
    child: child,
  );
}

class _AvailabilityWave extends CustomPainter {
  const _AvailabilityWave();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawOval(
      Rect.fromLTWH(size.width * 0.4, size.height * 0.56, size.width * 0.67, size.height * 0.7),
      Paint()..color = HostDashboardColors.white.withValues(alpha: 0.04),
    );
    canvas.drawOval(
      Rect.fromLTWH(-size.width * 0.2, size.height * 0.82, size.width * 0.85, size.height * 0.4),
      Paint()..color = HostDashboardColors.heroDeep.withValues(alpha: 0.1),
    );
  }

  @override
  bool shouldRepaint(_AvailabilityWave oldDelegate) => false;
}

class _MetricRays extends CustomPainter {
  const _MetricRays();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = HostDashboardColors.blue
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final origin = Offset(size.width - 20, 17);
    canvas.drawLine(origin + const Offset(-5, -5), origin + const Offset(-5, -10), paint);
    canvas.drawLine(origin + const Offset(1, -3), origin + const Offset(5, -7), paint);
    canvas.drawLine(origin + const Offset(3, 2), origin + const Offset(8, 2), paint);
  }

  @override
  bool shouldRepaint(_MetricRays oldDelegate) => false;
}

class _DashboardBackground extends CustomPainter {
  const _DashboardBackground();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = HostDashboardColors.cream);
    final blue = Rect.fromLTWH(size.width - 175, -90, 330, 390);
    canvas.drawOval(
      blue,
      Paint()
        ..color = HostDashboardColors.blueCloud.withValues(alpha: 0.86)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 46),
    );
    final coral = Rect.fromLTWH(-145, size.height - 330, 260, 460);
    canvas.drawOval(
      coral,
      Paint()
        ..color = HostDashboardColors.coral.withValues(alpha: 0.95)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 45),
    );
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = HostDashboardColors.white.withValues(alpha: 0.7);
    final top = Path()
      ..moveTo(size.width - 77, -20)
      ..cubicTo(size.width - 80, 80, size.width - 30, 145, size.width + 25, 174);
    canvas.drawPath(top, arc);
    final bottom = Path()
      ..moveTo(-35, size.height - 190)
      ..cubicTo(20, size.height - 155, 55, size.height - 105, 62, size.height + 15);
    canvas.drawPath(bottom, arc..color = HostDashboardColors.white.withValues(alpha: 0.48));
  }

  @override
  bool shouldRepaint(_DashboardBackground oldDelegate) => false;
}
