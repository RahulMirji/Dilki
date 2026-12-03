import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/ringing/ringing_controller.dart';
import 'package:dilki_mobile/features/calls/widgets/call_design.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// Outgoing calls share one identity and control layout with the connected call screens.
/// Media controls stay unavailable until the host answers and the connected screen takes over.
class RingingView extends StatelessWidget {
  const RingingView({
    super.key,
    required this.kind,
    required this.phase,
    required this.call,
    required this.offline,
    required this.photo,
    required this.muted,
    required this.speaker,
    required this.onMute,
    required this.onCancel,
    required this.onSpeaker,
    required this.onBackToProfile,
    this.showMediaControls = true,
    this.languageFallback = false,
  });

  final CallKind kind;
  final RingingPhase phase;

  /// The call once known (peer, rate); null while it is being placed.
  final CallSession? call;
  final bool offline;

  /// The host's photo (from the API), or null for fallback initials.
  final ImageProvider? photo;
  final bool muted;
  final bool speaker;
  final VoidCallback onMute;
  final VoidCallback onCancel;
  final VoidCallback onSpeaker;
  final VoidCallback onBackToProfile;
  final bool showMediaControls;
  final bool languageFallback;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final peer = call?.peer;
    final name = peer?.name;
    final rate = call?.ratePerMinute;
    final cancelling = phase == RingingPhase.cancelling || phase == RingingPhase.cancelled;
    final failure =
        offline ||
        phase == RingingPhase.busy ||
        phase == RingingPhase.unavailable ||
        phase == RingingPhase.blocked ||
        phase == RingingPhase.dropped ||
        phase == RingingPhase.insufficientBalance;
    final (status, body) = offline
        ? (l.ringOfflineTitle, name == null ? l.ringOfflineBodyNoName : l.ringOfflineBody(name))
        : switch (phase) {
            RingingPhase.busy => (l.hostsStatusBusy, l.ringBusyBody),
            RingingPhase.unavailable => (l.ringUnavailableTitle, l.ringNotCharged),
            RingingPhase.blocked => (l.ringUnavailableTitle, l.callInteractionBlocked),
            RingingPhase.dropped || RingingPhase.insufficientBalance => (l.ringDroppedTitle, l.ringDroppedBody),
            RingingPhase.connecting || RingingPhase.connected => (l.ringConnecting, null),
            RingingPhase.cancelling => (l.radarCancelling, null),
            RingingPhase.cancelled => (l.endedCallEnded, null),
            _ => (l.ringCallingNoName, null),
          };

    return CallCanvas(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header actions remain unavailable before the host answers.
          CallPeerHeader(name: name ?? l.brandName, subtitle: status, verified: peer?.verified ?? false),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: (constraints.maxHeight - 32).clamp(0, double.infinity)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CallAvatar(
                        name: name ?? l.brandName,
                        photo: photo,
                        diameter: constraints.maxHeight < 220
                            ? 96
                            : constraints.maxHeight < 340
                            ? 128
                            : 160,
                      ),
                      if (languageFallback && !failure && !cancelling) ...[
                        const SizedBox(height: 16),
                        FText(
                          l.qmLanguageFallback,
                          style: AppText.notice,
                          color: AppColors.slate,
                          align: TextAlign.center,
                        ),
                      ],
                      if (body != null) ...[
                        const SizedBox(height: 18),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Semantics(
                            liveRegion: true,
                            child: FText(body, style: AppText.body, color: AppColors.slate, align: TextAlign.center),
                          ),
                        ),
                      ],
                      if (peer != null && (peer.rating != null || peer.languages.isNotEmpty)) ...[
                        const SizedBox(height: 18),
                        _PeerFacts(peer: peer),
                      ],
                      if (!failure && rate != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.76),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const LucideIcon(LucideGlyph.gem, size: 15, color: AppColors.blue),
                              const SizedBox(width: 6),
                              Flexible(
                                child: FText(l.ringRate(rate), style: AppText.caption, align: TextAlign.center),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CallControls(
                  columns: 3,
                  actions: [
                    CallControlAction(glyph: LucideGlyph.volume2, label: l.inCallSpeaker),
                    CallControlAction(glyph: LucideGlyph.video, label: l.homeCardVideo),
                    CallControlAction(glyph: LucideGlyph.mic, label: l.callMute),
                    CallControlAction(glyph: LucideGlyph.smile, label: l.callControlEmojis),
                    CallControlAction(glyph: LucideGlyph.messageCircle, label: l.inCallChat),
                    CallControlAction(
                      glyph: LucideGlyph.phoneOff,
                      label: l.callControlEnd,
                      destructive: true,
                      busy: cancelling,
                      onPressed: cancelling ? null : onCancel,
                    ),
                  ],
                ),
                if (failure) ...[
                  const SizedBox(height: 16),
                  DilkiButton(
                    label: phase == RingingPhase.blocked ? l.radarBackHome : l.ringBackToProfile,
                    onPressed: onBackToProfile,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Only show peer facts supplied by the API; absent ratings and languages occupy no space.
class _PeerFacts extends StatelessWidget {
  const _PeerFacts({required this.peer});
  final CallPeer peer;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rating = peer.rating;
    final reviews = peer.reviewCount;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 8,
      children: [
        if (rating != null)
          Semantics(
            label: reviews == null ? rating.toStringAsFixed(1) : l.callRatingLabel(rating.toStringAsFixed(1), reviews),
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LucideIcon(LucideGlyph.star, size: 15, color: AppColors.warning),
                const SizedBox(width: 5),
                FText(rating.toStringAsFixed(1), style: AppText.caption),
              ],
            ),
          ),
        if (peer.languages.isNotEmpty)
          FText(peer.languages.join(' · '), style: AppText.caption, color: AppColors.slate, align: TextAlign.center),
      ],
    );
  }
}
