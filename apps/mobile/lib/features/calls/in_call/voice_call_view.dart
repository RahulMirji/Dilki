import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/low_balance/low_balance_widgets.dart';
import 'package:dilki_mobile/features/calls/widgets/call_design.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// The voice-call identity, truthful connection state, and six primary controls.
/// The media connection belongs to the application; this view only emits user actions.
class VoiceCallView extends StatelessWidget {
  const VoiceCallView({
    super.key,
    required this.name,
    required this.verified,
    required this.timer,
    required this.rate,
    required this.media,
    required this.photo,
    this.reconnecting = false,
    this.connecting = false,
    this.nonBillable = false,
    this.reducedMotion = false,
    this.graceSeconds,
    this.lowBalance = false,
    this.ending = false,
    this.upgrade,
    this.onVideo,
    this.onMore,
    this.onChat,
    this.onEmojis,
    this.onMinimize,
    required this.onMute,
    required this.onEnd,
    required this.onSpeaker,
    required this.onAddDiamonds,
  });

  final String name;
  final bool verified;
  final String timer;
  final int? rate;
  final CallMediaState media;
  final ImageProvider? photo;
  final bool reconnecting;
  final bool connecting;
  final bool nonBillable;

  /// Respects the system's reduced-motion preference for the speaking treatment.
  final bool reducedMotion;
  final int? graceSeconds;
  final bool lowBalance;
  final bool ending;

  /// An actual pending video request or other call-owned status, above the dock.
  final Widget? upgrade;
  final VoidCallback? onVideo;
  final VoidCallback? onMore;
  final VoidCallback? onChat;
  final VoidCallback? onEmojis;
  final VoidCallback? onMinimize;
  final VoidCallback onMute;
  final VoidCallback onEnd;
  final VoidCallback onSpeaker;
  final VoidCallback onAddDiamonds;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final compactScript = language == 'ta' || language == 'te';
    final hostMuted = media.remoteMuted && !reconnecting && !connecting;
    final subtitle = connecting
        ? l.callConnectingAudio
        : reconnecting
        ? l.inCallReconnecting
        : hostMuted
        ? l.inCallHostMuted(name)
        : timer;
    final rate = this.rate;
    return CallCanvas(
      child: Column(
        children: [
          CallPeerHeader(
            name: name,
            subtitle: subtitle,
            verified: verified,
            onMinimize: ending ? null : onMinimize,
            onSafety: ending ? null : onMore,
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                fit: StackFit.expand,
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: (constraints.maxHeight - 16).clamp(0, double.infinity)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CallAvatar(
                            name: name,
                            photo: photo,
                            diameter: constraints.maxHeight < 220
                                ? 96
                                : constraints.maxHeight < 340
                                ? 128
                                : 160,
                            speaking:
                                media.remoteSpeaking && !hostMuted && !reconnecting && !connecting && !reducedMotion,
                          ),
                          if (media.quality == CallLinkQuality.weak && !reconnecting) ...[
                            const SizedBox(height: 16),
                            FText(
                              l.inCallWeakTitle,
                              style: AppText.notice,
                              color: AppColors.slate,
                              align: TextAlign.center,
                            ),
                          ],
                          if (media.route == AudioRoute.bluetooth) ...[
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const LucideIcon(LucideGlyph.bluetooth, color: AppColors.blue, size: 18),
                                const SizedBox(width: 6),
                                Flexible(child: FText(l.inCallBluetooth, style: AppText.caption)),
                              ],
                            ),
                          ],
                          if (graceSeconds != null || lowBalance) ...[
                            const SizedBox(height: 20),
                            LowBalanceBanner(graceSeconds: graceSeconds, onAdd: onAddDiamonds),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (upgrade != null) ...[
                    ColoredBox(color: AppColors.cream.withValues(alpha: 0.72)),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: (constraints.maxHeight - 16).clamp(0, double.infinity),
                          ),
                          child: upgrade!,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (nonBillable || rate != null) ...[
            const SizedBox(height: 8),
            Glass(
              radius: 20,
              shadow: false,
              opacity: 0.65,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: FText(
                  nonBillable ? l.callNonBillable : l.inCallRate(rate!),
                  style: compactScript ? AppText.caption.copyWith(size: 11, lineHeight: 16) : AppText.caption,
                  color: AppColors.slate,
                  align: TextAlign.center,
                ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: CallControls(
              columns: 3,
              actions: [
                CallControlAction(
                  glyph: media.route == AudioRoute.bluetooth ? LucideGlyph.bluetooth : LucideGlyph.volume2,
                  label: l.inCallSpeaker,
                  selected: media.route == AudioRoute.speaker,
                  onPressed: ending ? null : onSpeaker,
                ),
                CallControlAction(glyph: LucideGlyph.video, label: l.homeCardVideo, onPressed: ending ? null : onVideo),
                CallControlAction(
                  glyph: media.muted ? LucideGlyph.micOff : LucideGlyph.mic,
                  label: media.muted ? l.inCallUnmute : l.inCallMute,
                  selected: media.muted,
                  onPressed: ending ? null : onMute,
                ),
                CallControlAction(
                  glyph: LucideGlyph.smile,
                  label: l.callControlEmojis,
                  onPressed: ending ? null : onEmojis,
                ),
                CallControlAction(
                  glyph: LucideGlyph.messageCircle,
                  label: l.inCallChat,
                  onPressed: ending ? null : onChat,
                ),
                CallControlAction(
                  glyph: LucideGlyph.phoneOff,
                  label: l.callControlEnd,
                  destructive: true,
                  busy: ending,
                  onPressed: ending ? null : onEnd,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
