import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:frndu_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:frndu_mobile/features/host_ops/host_ops_format.dart';
import 'package:frndu_mobile/features/host_ops/widgets/host_switch.dart';
import 'package:frndu_mobile/features/hosts/widgets/host_bits.dart';
import 'package:frndu_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/avatar/avatar.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';
import 'package:intl/intl.dart' show NumberFormat;

/// 24 Host Dashboard (`s24_body` in `_gen/screens_d.py`): the T2 header (avatar and greeting),
/// the content between y 103 and 24 px above the host bar, and nothing else. The bar belongs to
/// the app shell (00), which draws it over this view.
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
    required this.onHistory,
    required this.onEarnings,
    required this.onProfile,
    this.scrollController,
  });

  final DashboardState state;

  /// The host's nickname for the greeting; null while the shell summary is not there.
  final String? name;
  final ImageProvider? avatar;
  final String? initial;

  /// The device has a network connection (the Network item of Connection health).
  final bool deviceOnline;
  final VoidCallback onAvatar;
  final ValueChanged<bool> onMaster;
  final void Function(HostChannel channel, bool on) onChannel;
  final VoidCallback onRetry;
  final VoidCallback onHistory;
  final VoidCallback onEarnings;
  final VoidCallback onProfile;
  final ScrollController? scrollController;

  /// Content top (under the header). The content runs under the floating host bar to the
  /// bottom edge; the scroll padding lets the last card clear the bar.
  static const contentTop = 103.0;
  static const contentBottomInset = 0.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = this.name;
    return FrnduBackground(
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: contentTop,
            bottom: contentBottomInset,
            child: ClipRect(
              child: switch (state) {
                DashboardLoading() => const _LoadingBody(),
                DashboardFailed() => _ErrorBody(onRetry: onRetry),
                final DashboardLoaded s => _LoadedBody(view: this, s: s),
              },
            ),
          ),
          Positioned(
            left: 20,
            top: 51,
            child: Semantics(
              button: true,
              label: l.dashMenu,
              onTap: onAvatar,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAvatar,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: FrnduAvatar(size: 40, image: avatar, initial: initial),
                ),
              ),
            ),
          ),
          if (name != null)
            Positioned(
              left: 72,
              right: 24,
              top: 0,
              child: IgnorePointer(
                child: Semantics(header: true, child: LineText(l.dashGreeting(name), style: AppText.h4, baseline: 81)),
              ),
            ),
        ],
      ),
    );
  }
}

class _LoadedBody extends StatelessWidget {
  const _LoadedBody({required this.view, required this.s});

  final DashboardView view;
  final DashboardLoaded s;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = s.availability;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final number = NumberFormat.decimalPattern(locale);
    final notice = s.notice;
    final banners = <Widget>[
      if (s.saveFailed) PersistentBanner(message: l.dashSaveError, variant: BannerVariant.error),
      if (!view.deviceOnline) PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
      if (notice != null && !a.online)
        PersistentBanner(message: l.dashAutoOffline(notice.missedCalls), variant: BannerVariant.warning),
    ];
    final noChannel = !a.canTakeCalls;
    return SingleChildScrollView(
      controller: view.scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32 + 122),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final b in banners) ...[b, const SizedBox(height: 12)],
          if (banners.isNotEmpty) const SizedBox(height: 4),
          _MasterCard(availability: a, onChanged: view.onMaster),
          const SizedBox(height: 12),
          _ChannelsCard(availability: a, onChanged: view.onChannel),
          const SizedBox(height: 8),
          FText(l.dashChannelsHint, style: AppText.caption, color: noChannel ? AppColors.error : null),
          const SizedBox(height: 24),
          SizedBox(
            height: 20,
            child: Semantics(header: true, child: LineText(l.dashToday, style: AppText.label, baseline: 15)),
          ),
          const SizedBox(height: 12),
          // Two stat cards per row share the width (165 each on the 390 frame).
          Row(
            children: [
              Expanded(
                child: _StatCard(value: number.format(s.stats.diamonds), label: l.dashDiamondsEarned, diamond: true),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(value: number.format(s.stats.callsCompleted), label: l.dashCallsCompleted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(value: hostDuration(l, s.stats.talkSeconds), label: l.dashTalkTime),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(value: number.format(s.stats.missedCalls), label: l.dashMissedCalls),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _HealthCard(
            items: [
              (LucideGlyph.signal, l.dashNetwork, view.deviceOnline, l.dashHealthGood, l.dashHealthNoConnection),
              (
                LucideGlyph.mic,
                l.dashMicrophone,
                s.granted.contains(AppPermission.microphone),
                l.dashHealthReady,
                l.dashHealthOff,
              ),
              (
                LucideGlyph.camera,
                l.dashCamera,
                s.granted.contains(AppPermission.camera),
                l.dashHealthReady,
                l.dashHealthOff,
              ),
            ],
          ),
          const SizedBox(height: 24),
          // The three quick links share the width (106 each on the 390 frame).
          Row(
            children: [
              Expanded(
                child: _QuickLink(glyph: LucideGlyph.phone, label: l.dashLinkCallHistory, onTap: view.onHistory),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickLink(glyph: LucideGlyph.wallet, label: l.dashLinkEarnings, onTap: view.onEarnings),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickLink(glyph: LucideGlyph.user, label: l.dashLinkProfile, onTap: view.onProfile),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MasterCard extends StatelessWidget {
  const _MasterCard({required this.availability, required this.onChanged});

  final HostAvailability availability;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = availability;
    final live = a.online || a.onCall;
    final title = a.onCall ? l.dashOnCallTitle : (a.online ? l.dashOnlineTitle : l.dashOfflineTitle);
    final caption = a.onCall ? l.dashOnCallCaption : (a.online ? l.dashOnlineCaption : l.dashOfflineCaption);
    return Glass(
      radius: 20,
      child: SizedBox(
        height: 88,
        child: Stack(
          children: [
            if (live)
              const Positioned(
                left: 16,
                top: 25,
                child: SizedBox.square(
                  dimension: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
                  ),
                ),
              ),
            Positioned(
              left: live ? 36 : 16,
              right: 84,
              top: 0,
              child: Semantics(liveRegion: true, child: LineText(title, style: AppText.h3, baseline: 38)),
            ),
            Positioned(left: 16, right: 84, top: 0, child: LineText(caption, style: AppText.caption, baseline: 64)),
            Positioned(
              right: 12,
              top: 20,
              child: HostSwitch(
                on: live,
                label: l.dashMasterSwitch,
                color: AppColors.success,
                large: true,
                disabled: a.onCall || (!a.online && !a.canTakeCalls),
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChannelsCard extends StatelessWidget {
  const _ChannelsCard({required this.availability, required this.onChanged});

  final HostAvailability availability;
  final void Function(HostChannel channel, bool on) onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = [
      (HostChannel.voice, LucideGlyph.phone, l.dashVoiceMode),
      (HostChannel.video, LucideGlyph.video, l.dashVideoMode),
      (HostChannel.chat, LucideGlyph.messageSquare, l.dashChatMode),
    ];
    return Glass(
      radius: 20,
      child: SizedBox(
        height: 168,
        child: Stack(
          children: [
            for (final (i, (channel, glyph, label)) in rows.indexed) ...[
              Positioned(
                left: 16,
                top: i * 56 + 16,
                child: LucideIcon(glyph, size: 24, color: AppColors.navy),
              ),
              Positioned(
                left: 52,
                right: 90,
                top: i * 56.0,
                child: LineText(label, style: AppText.bodyMedium, baseline: 33),
              ),
              Positioned(
                right: 12,
                top: i * 56 + 4,
                child: HostSwitch(
                  on: availability.channel(channel),
                  label: label,
                  onChanged: (on) => onChanged(channel, on),
                ),
              ),
              if (i < rows.length - 1)
                Positioned(
                  left: 16,
                  right: 16,
                  top: i * 56 + 55.5,
                  height: 1,
                  child: const ColoredBox(color: AppColors.cardBorder),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.value, required this.label, this.diamond = false});

  final String value;
  final String label;
  final bool diamond;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Glass(
        radius: 20,
        child: SizedBox(
          height: 88,
          child: Stack(
            children: [
              if (diamond)
                const Positioned(
                  left: 16,
                  top: 20,
                  child: LucideIcon(LucideGlyph.gem, size: 22, color: AppColors.blue),
                ),
              Positioned(
                left: diamond ? 44 : 16,
                right: 8,
                top: 0,
                child: LineText(value, style: AppText.h2, baseline: 42),
              ),
              Positioned(left: 16, right: 8, top: 0, child: LineText(label, style: AppText.caption, baseline: 68)),
            ],
          ),
        ),
      ),
    );
  }
}

class _HealthCard extends StatelessWidget {
  const _HealthCard({required this.items});

  /// Glyph, label, ok, text when ok, text when not.
  final List<(LucideGlyph, String, bool, String, String)> items;

  static const height = 128.0;

  static const _title = FStyle(size: 16, weight: FontWeight.w700, lineHeight: 22);
  static const _small = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 16);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final allOk = items.every((i) => i.$3);
    return Glass(
      radius: 20,
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned(
              left: 16,
              right: 150,
              top: 0,
              child: Semantics(header: true, child: LineText(l.dashHealthTitle, style: _title, baseline: 34)),
            ),
            Positioned(
              left: 16,
              right: 16,
              top: 0,
              child: LineText(
                allOk ? l.dashHealthSubtitle : l.dashHealthSubtitleIssue,
                style: AppText.caption,
                baseline: 54,
              ),
            ),
            // The summary pill, top right: a status dot and the summary.
            Positioned(
              right: 16,
              top: 16,
              height: 28,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: allOk ? AppColors.successTint : AppColors.warningTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Dot(ok: allOk, size: 8),
                      const SizedBox(width: 6),
                      FText(
                        allOk ? l.dashHealthAllReady : l.dashHealthAttention,
                        style: _small,
                        color: allOk ? AppColors.success : AppColors.warning,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // The three items keep their own width and share the rest equally around two
            // hairlines; when a translation is too long for that, each gets a third.
            Positioned(
              left: 16,
              right: 16,
              top: 76,
              height: _HealthItem.tile,
              child: LayoutBuilder(
                builder: (context, c) {
                  final natural = [
                    for (final (_, label, ok, good, bad) in items) _HealthItem.widthFor(label, ok ? good : bad),
                  ];
                  final fits = natural.fold(0.0, (a, w) => a + w) + 2 <= c.maxWidth;
                  final cap = (c.maxWidth - 2) / 3;
                  return Row(
                    children: [
                      for (final (i, (glyph, label, ok, good, bad)) in items.indexed) ...[
                        if (i > 0) ...[
                          const Spacer(),
                          const SizedBox(
                            width: 1,
                            height: _HealthItem.tile + 8,
                            child: ColoredBox(color: AppColors.border),
                          ),
                          const Spacer(),
                        ],
                        SizedBox(
                          width: fits ? natural[i] : cap,
                          child: _HealthItem(glyph: glyph, label: label, ok: ok, status: ok ? good : bad),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One check: a soft 30 px tile with the Slate glyph, the name, and a status dot with the status.
class _HealthItem extends StatelessWidget {
  const _HealthItem({required this.glyph, required this.label, required this.ok, required this.status});

  final LucideGlyph glyph;
  final String label;
  final bool ok;
  final String status;

  static const tile = 30.0;

  /// The tile, its 6 px gap, and the wider of the name and the dot with the status.
  static double widthFor(String label, String status) {
    double measure(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: _HealthCard._small.textStyle()),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final w = painter.width;
      painter.dispose();
      return w;
    }

    return (tile + 6 + math.max(measure(label), 11 + measure(status))).ceilToDouble();
  }

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: tile,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.navy.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: LucideIcon(glyph, size: 16, color: AppColors.slate)),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: SizedBox(
            height: tile,
            child: Stack(
              children: [
                LineText(label, style: _HealthCard._small, baseline: 12),
                Padding(
                  padding: const EdgeInsets.only(left: 11),
                  child: LineText(
                    status,
                    style: _HealthCard._small,
                    baseline: 27,
                    color: ok ? AppColors.success : AppColors.warning,
                  ),
                ),
                Positioned(left: 0, top: 20, child: _Dot(ok: ok, size: 6)),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// A Success dot, or a Warning one when the check fails.
class _Dot extends StatelessWidget {
  const _Dot({required this.ok, required this.size});

  final bool ok;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(color: ok ? AppColors.success : AppColors.warning, shape: BoxShape.circle),
    ),
  );
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({required this.glyph, required this.label, required this.onTap});

  final LucideGlyph glyph;
  final String label;
  final VoidCallback onTap;

  /// The label is 14/600, or 12 when it is 92 px or wider (`quick_links()`).
  static double _size(String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: AppText.label.textStyle()),
      textDirection: TextDirection.ltr,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width < 92 ? 14 : 12;
  }

  @override
  Widget build(BuildContext context) {
    final style = AppText.label.copyWith(size: _size(label));
    return Tap(
      label: label,
      onTap: onTap,
      child: Glass(
        radius: 20,
        child: SizedBox(
          height: 88,
          child: Stack(
            children: [
              // The icon is centred over the label (x 41 of the 106 px link on the frame).
              Positioned(
                left: 0,
                right: 0,
                top: 18,
                child: Center(child: LucideIcon(glyph, size: 24, color: AppColors.blue)),
              ),
              Positioned(
                left: 4,
                right: 4,
                top: 0,
                child: LineText(label, style: style, baseline: 65, align: TextAlign.center),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    Widget statCard() => const Expanded(
      child: Glass(
        radius: 20,
        child: SizedBox(
          height: 88,
          child: Stack(
            children: [
              Positioned(left: 16, top: 18, child: Skeleton(width: 70, height: 24)),
              Positioned(left: 16, top: 56, child: Skeleton(width: 100, height: 12)),
            ],
          ),
        ),
      ),
    );
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Glass(
            radius: 20,
            child: SizedBox(
              height: 88,
              child: Stack(
                children: [
                  Positioned(left: 16, top: 20, child: Skeleton(width: 150, height: 22)),
                  Positioned(left: 16, top: 54, child: Skeleton(width: 190, height: 14)),
                  Positioned(right: 16, top: 26, child: Skeleton(width: 64, height: 36, radius: 18)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Glass(
            radius: 20,
            child: SizedBox(
              height: 168,
              child: Stack(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    Positioned(left: 16, top: 16.0 + i * 56, child: const Skeleton(width: 24, height: 24)),
                    Positioned(left: 52, top: 21.0 + i * 56, child: const Skeleton(width: 120, height: 14)),
                    Positioned(right: 16, top: 12.0 + i * 56, child: const Skeleton(width: 52, height: 32, radius: 16)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 50),
          const Align(alignment: Alignment.centerLeft, child: Skeleton(width: 60, height: 16)),
          const SizedBox(height: 16),
          Row(children: [statCard(), const SizedBox(width: 12), statCard()]),
          const SizedBox(height: 12),
          Row(children: [statCard(), const SizedBox(width: 12), statCard()]),
        ],
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PersistentBanner(message: l.dashLoadError, variant: BannerVariant.error),
          const SizedBox(height: 79),
          Center(
            child: SizedBox.square(
              dimension: 80,
              child: DecoratedBox(
                decoration: const BoxDecoration(color: AppColors.coralTint, shape: BoxShape.circle),
                child: Center(child: LucideIcon(LucideGlyph.refreshCw, size: 40, color: AppColors.coral)),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Semantics(
            liveRegion: true,
            child: FText(l.dashErrorTitle, style: AppText.h4, align: TextAlign.center),
          ),
          const SizedBox(height: 4),
          FText(l.dashErrorBody, style: AppText.body, align: TextAlign.center),
          const SizedBox(height: 20),
          Center(
            child: SizedBox(
              width: 160,
              child: FrnduButton(label: l.dashRetry, kind: FrnduButtonKind.secondary, onPressed: onRetry),
            ),
          ),
        ],
      ),
    );
  }
}
