import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/host_dashboard_theme.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:dilki_mobile/features/host_ops/host_ops_format.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/host_dashboard_art.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/icons/power_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/adaptive_scroll_body.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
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
  static const availabilityCardKey = ValueKey('dashboard-availability-card');
  static const availabilityButtonKey = ValueKey('dashboard-availability-button');
  static const powerIconKey = ValueKey('dashboard-power-icon');
  static const onlineIndicatorKey = ValueKey('dashboard-online-indicator');
  static const voiceCardKey = ValueKey('dashboard-voice-card');
  static const videoCardKey = ValueKey('dashboard-video-card');
  static const voiceSwitchKey = ValueKey('dashboard-voice-switch');
  static const videoSwitchKey = ValueKey('dashboard-video-switch');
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
    if (state case DashboardFailed(:final failure)) {
      return DilkiBackground.dashboard(
        child: NavigationScrollFrame(
          initialHeaderHeight: 52,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
            child: _Header(name: name, avatar: avatar, initial: initial, onAvatar: onAvatar),
          ),
          body: Padding(
            padding: EdgeInsets.only(bottom: DilkiBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom)),
            child: FailureStateRegion(
              child: FailureStateCard(
                title: l.dashErrorTitle,
                failure: failure,
                online: deviceOnline,
                onRetry: onRetry,
                retryLabel: l.dashRetry,
              ),
            ),
          ),
          controller: scrollController,
        ),
      );
    }

    return DilkiBackground.dashboard(
      child: NavigationScrollFrame(
        initialHeaderHeight: 52,
        header: Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
          child: _Header(name: name, avatar: avatar, initial: initial, onAvatar: onAvatar),
        ),
        body: AdaptiveScrollBody(
          controller: scrollController,
          mainAxisAlignment: loaded == null ? MainAxisAlignment.start : MainAxisAlignment.spaceBetween,
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            DilkiBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom) + 16,
          ),
          children: [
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
            ] else if (state case DashboardFailed(:final failure))
              FailureStateCard(
                title: l.dashErrorTitle,

                failure: failure,
                online: deviceOnline,
                onRetry: onRetry,
                retryLabel: l.dashRetry,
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
        controller: scrollController,
      ),
    );
  }

  List<Widget> _banners(AppLocalizations l, DashboardLoaded s) {
    final a = s.availability;
    final items = <Widget>[
      if (a.backgroundReason == 'PUSH_UNAVAILABLE')
        PersistentBanner(message: l.dashBackgroundUnavailable, variant: BannerVariant.warning),
      if (!a.online && a.backgroundReason == 'EXPIRED')
        PersistentBanner(message: l.dashAvailabilityExpired, variant: BannerVariant.warning),
      if (s.saveFailed && s.saveFailure is! CancelledFailure)
        PersistentBanner(
          message: FailureMessage.resolve(
            l,
            failure: s.saveFailure,
            title: l.dashSaveError,
            online: deviceOnline,
          ).description,
          variant: BannerVariant.error,
        ),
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
    final unavailable = a.onCall || a.onlineElsewhere || (!deviceOnline && !a.online);
    final disabled = state.saving || unavailable;
    // Channel writes share the request lock, but must not flash the presence action.
    final dimmed = unavailable || state.pendingOnline != null;
    final onTap = disabled
        ? null
        : state.connectionUncertain && deviceOnline
        ? widget.onRetry
        : () => widget.onChanged(!a.online);
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(21.6),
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
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 21.6, vertical: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(liveRegion: true, child: FText(title, style: HostDashboardText.availability)),
                              const SizedBox(height: 3.6),
                              FText(body, style: HostDashboardText.availabilityBody),
                            ],
                          ),
                        ),
                        const SizedBox(width: 9),
                        ExcludeSemantics(
                          child: AnimatedBuilder(
                            animation: _ring,
                            child: Image.asset(
                              HostDashboardArt.headphones,
                              width: compact ? 75.6 : 93.6,
                              height: compact ? 75.6 : 93.6,
                            ),
                            builder: (context, child) {
                              final t = _ring.value;
                              final envelope = math.sin(math.pi * t) * (1 - t);
                              final wave = math.sin(t * math.pi * 10) * envelope;
                              return Transform.rotate(
                                key: DashboardView.headphonesMotionKey,
                                angle: wave * 0.055,
                                child: Transform.translate(offset: Offset(wave * 1.62, -envelope * 0.72), child: child),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12.6),
                    ConstrainedBox(
                      key: DashboardView.availabilityButtonKey,
                      constraints: const BoxConstraints(minHeight: 47.142),
                      child: Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(27),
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
                                      constraints: const BoxConstraints(minHeight: 47.142),
                                      padding: const EdgeInsets.symmetric(horizontal: 14.4, vertical: 11.871),
                                      foregroundDecoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(27),
                                        border: Border.all(color: HostDashboardColors.white.withValues(alpha: 0.9)),
                                      ),
                                      child: Opacity(
                                        opacity: dimmed ? 0.65 : 1,
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            SizedBox.square(
                                              dimension: 21.6,
                                              child: Stack(
                                                clipBehavior: Clip.none,
                                                alignment: Alignment.center,
                                                children: [
                                                  const PowerIcon(
                                                    key: DashboardView.powerIconKey,
                                                    size: 19.8,
                                                    color: HostDashboardColors.blue,
                                                  ),
                                                  Positioned(
                                                    top: -0.9,
                                                    right: -0.9,
                                                    child: Opacity(
                                                      key: DashboardView.onlineIndicatorKey,
                                                      opacity: progress,
                                                      child: Container(
                                                        width: 7.2,
                                                        height: 7.2,
                                                        decoration: BoxDecoration(
                                                          color: AppColors.success,
                                                          shape: BoxShape.circle,
                                                          border: Border.all(
                                                            color: HostDashboardColors.white,
                                                            width: 1.26,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 9),
                                            Flexible(
                                              child: FText(
                                                action,
                                                style: HostDashboardText.action,
                                                color: color,
                                                align: TextAlign.center,
                                              ),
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
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    return Semantics(
      key: DashboardView.availabilityCardKey,
      button: true,
      enabled: !disabled,
      toggled: a.online,
      label: l.dashMasterSwitch,
      value: title,
      hint: action,
      liveRegion: true,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: card),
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
    final cards = [
      _PreferenceCard(
        key: DashboardView.voiceCardKey,
        switchKey: DashboardView.voiceSwitchKey,
        glyph: LucideGlyph.phone,
        title: l.dashVoiceCalls,
        caption: l.dashVoiceCallsBody,
        startColor: HostDashboardColors.voiceLight,
        accent: HostDashboardColors.voiceBlue,
        on: a.voice,
        disabled: disabled,
        onChanged: (value) => onChanged(HostChannel.voice, value),
      ),
      _PreferenceCard(
        key: DashboardView.videoCardKey,
        switchKey: DashboardView.videoSwitchKey,
        glyph: LucideGlyph.video,
        title: l.dashVideoCalls,
        caption: l.dashVideoCallsBody,
        startColor: HostDashboardColors.videoLight,
        accent: HostDashboardColors.videoPurple,
        on: a.video,
        disabled: disabled,
        onChanged: (value) => onChanged(HostChannel.video, value),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7),
          child: Row(
            key: DashboardView.preferencesHeadingKey,
            children: [
              Expanded(
                child: Semantics(header: true, child: FText(l.dashCallPreferences, style: HostDashboardText.today)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          key: DashboardView.preferencesPanelKey,
          builder: (context, constraints) {
            final stack = constraints.maxWidth < 300 || MediaQuery.textScalerOf(context).scale(16) > 20;
            if (stack) return Column(children: [cards[0], const SizedBox(height: 12), cards[1]]);
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 10),
                  Expanded(child: cards[1]),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _PreferenceCard extends StatelessWidget {
  const _PreferenceCard({
    super.key,
    required this.switchKey,
    required this.glyph,
    required this.title,
    required this.caption,
    required this.startColor,
    required this.accent,
    required this.on,
    required this.disabled,
    required this.onChanged,
  });
  final Key switchKey;
  final LucideGlyph glyph;
  final String title;
  final String caption;
  final Color startColor;
  final Color accent;
  final bool on;
  final bool disabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final onTap = disabled ? null : () => onChanged(!on);
    return Semantics(
      toggled: on,
      enabled: !disabled,
      label: title,
      value: caption,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                HostDashboardColors.white.withValues(alpha: 0.93),
                Color.lerp(HostDashboardColors.white, accent, 0.045)!,
              ],
            ),
            boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.045), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: HostDashboardColors.white, width: 1.4),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: CustomPaint(
              painter: _PreferenceWave(accent),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(13),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [startColor, accent],
                          ),
                        ),
                        child: Center(
                          child: glyph == LucideGlyph.phone
                              ? const SizedBox.square(dimension: 26, child: CustomPaint(painter: _FilledPhonePainter()))
                              : const LucideIcon(
                                  LucideGlyph.video,
                                  size: 26,
                                  color: HostDashboardColors.white,
                                  strokeWidth: 2.4,
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(child: FText(title, style: HostDashboardText.preferenceTitle)),
                        const SizedBox(width: 5),
                        Opacity(
                          opacity: disabled ? 0.5 : 1,
                          child: _PreferenceSwitch(key: switchKey, on: on),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    FText(caption, style: HostDashboardText.preferenceBody),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The entire card owns interaction; this is the animated switch's visual state.
class _PreferenceSwitch extends StatelessWidget {
  const _PreferenceSwitch({super.key, required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 180);
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeInOut,
      width: 42,
      height: 24,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: on ? HostDashboardColors.voiceBlue : AppColors.disabledButton,
      ),
      child: AnimatedAlign(
        duration: duration,
        curve: Curves.easeInOut,
        alignment: on ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: HostDashboardColors.white,
            boxShadow: [
              BoxShadow(
                color: HostDashboardColors.ink.withValues(alpha: 0.13),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreferenceWave extends CustomPainter {
  const _PreferenceWave(this.accent);
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * 0.93)
      ..cubicTo(
        size.width * 0.23,
        size.height * 0.68,
        size.width * 0.3,
        size.height * 1.08,
        size.width * 0.56,
        size.height * 0.92,
      )
      ..cubicTo(
        size.width * 0.75,
        size.height * 0.82,
        size.width * 0.88,
        size.height * 0.75,
        size.width,
        size.height * 0.73,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [accent.withValues(alpha: 0.06), accent.withValues(alpha: 0.14)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_PreferenceWave oldDelegate) => oldDelegate.accent != accent;
}

class _FilledPhonePainter extends CustomPainter {
  const _FilledPhonePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24);
    canvas.drawPath(LucideIcon.pathOf(LucideGlyph.phone), Paint()..color = HostDashboardColors.white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FilledPhonePainter oldDelegate) => false;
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
    final available = stats != null && stats.activityAvailable;
    final earningsAvailable = stats != null && stats.earningsAvailable;
    final number = NumberFormat.decimalPattern(l.localeName);
    final values = <(LucideGlyph, String, String, bool)>[
      (
        stats?.earningsPaise == null ? LucideGlyph.gem : LucideGlyph.wallet,
        earningsAvailable
            ? (stats.earningsPaise == null
                  ? number.format(stats.diamonds)
                  : NumberFormat.currency(
                      locale: l.localeName,
                      symbol: '₹',
                      decimalDigits: 0,
                    ).format(stats.earningsPaise! / 100))
            : l.dashMetricUnavailable,
        stats?.earningsPaise == null ? l.dashDiamondsEarned : l.hostWalletTitle,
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
        available
            ? (stats.talkSeconds < 3600
                  ? '${number.format(stats.talkSeconds ~/ 60)}m'
                  : hostDuration(l, stats.talkSeconds))
            : l.dashMetricUnavailable,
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
          FailureStateCard(
            title: l.dashStatsError,
            failure: state.statsFailure,
            onRetry: onRetry,
            retryLabel: l.dashRetry,
            compact: true,
          ),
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
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 88),
    child: _Surface(
      accent: accent,
      child: CustomPaint(
        painter: accent ? const _MetricRays() : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  LucideIcon(glyph, size: 22, color: color, strokeWidth: 1.8),
                  const SizedBox(width: 10),
                  Expanded(
                    child: loading
                        ? const Skeleton(width: 46, height: 25)
                        : FText(value, style: HostDashboardText.value, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              FText(label, style: HostDashboardText.metric, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Surface extends StatelessWidget {
  const _Surface({required this.child, this.accent = false});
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
