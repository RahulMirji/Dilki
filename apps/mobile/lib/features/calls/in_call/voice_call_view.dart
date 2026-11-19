import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/calls/in_call/call_media.dart';
import 'package:frndu_mobile/features/calls/low_balance/low_balance_widgets.dart';
import 'package:frndu_mobile/features/calls/widgets/call_button.dart';
import 'package:frndu_mobile/features/calls/widgets/call_frame.dart';
import 'package:frndu_mobile/features/calls/widgets/call_halo.dart';
import 'package:frndu_mobile/features/calls/widgets/waveform.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/art/art_assets.g.dart';
import 'package:frndu_mobile/shared/art/art_image.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/feedback/spinner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// 20 Voice Call, drawn from one state (`voice_call()` in the design generator): the Frndu mark
/// and name, the frosted per-minute pill, an optional banner at y 111, the photo in its halo at
/// y 318, the name, the timer (or the reconnecting or host-muted line), the Bluetooth pill, the
/// waveform and Mute / End Call / Speaker.
///
/// The brand row and the banner follow the top of the screen, the photo-to-waveform group stays
/// centred in the height and the controls keep their distance from the bottom ([CallFrame]);
/// every group is centred on the screen's width.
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
    this.reducedMotion = false,
    this.graceSeconds,
    this.lowBalance = false,
    this.ending = false,
    this.upgrade,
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

  /// The system asks to reduce motion: no rings or orbit dots, and a still waveform.
  final bool reducedMotion;
  final int? graceSeconds;
  final bool lowBalance;
  final bool ending;

  /// Switching to video (20 Request Video, the 20.1 card): laid out across the width, its bottom
  /// 16 px above the controls, over the waveform when it is taller than the gap.
  final Widget? upgrade;
  final VoidCallback onMute;
  final VoidCallback onEnd;
  final VoidCallback onSpeaker;
  final VoidCallback onAddDiamonds;

  static const _brand = FStyle(size: 18, weight: FontWeight.w700, lineHeight: 26);
  static const _pill = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20);
  static const _name = FStyle(size: 30, weight: FontWeight.w700, lineHeight: 38, letterSpacing: -0.5);
  static const _sub = FStyle(size: 15, weight: FontWeight.w500, lineHeight: 22, color: AppColors.slate);

  static const double _cy = 318;

  @override
  Widget build(BuildContext context) =>
      FrnduBackground(child: LayoutBuilder(builder: (context, c) => _build(context, CallFrame.of(context, c))));

  Widget _build(BuildContext context, CallFrame f) {
    final l = AppLocalizations.of(context);
    final dy = f.top;
    final my = f.middle;
    final by = f.bottom;
    final cx = f.cx;
    final rate = this.rate;
    final reduced = reducedMotion;
    final bluetooth = media.route == AudioRoute.bluetooth;
    final hostMuted = media.remoteMuted && !reconnecting;
    final grace = graceSeconds;
    const logo = ArtAssets.logoMark;
    const logoScale = 40 / 168;

    Widget line(String text, FStyle style, double baseline, {TextAlign align = TextAlign.start, Color? color}) =>
        BaselineBox(
          baseline: baseline,
          style: style,
          child: FText(text, style: style, color: color, align: align, maxLines: 1, overflow: TextOverflow.ellipsis),
        );

    final sub = reconnecting ? l.inCallReconnecting : (hostMuted ? l.inCallHostMuted(name) : timer);

    return Stack(
      children: [
        Positioned(
          left: 46 + logo.dx * logoScale,
          top: 79 + dy + logo.dy * logoScale,
          width: logo.width * logoScale,
          height: logo.height * logoScale,
          child: const FittedBox(child: ArtImage(logo)),
        ),
        Positioned(left: 72, right: 160, top: dy, child: line(l.inCallBrand, _brand, 85)),
        if (rate != null)
          Positioned(
            right: 24,
            top: 59 + dy,
            child: SizedBox(
              height: 40,
              child: Glass(
                radius: 20,
                child: Padding(
                  padding: const EdgeInsets.only(left: 14, right: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: LucideIcon(LucideGlyph.gem, size: 18, color: AppColors.blue),
                      ),
                      const SizedBox(width: 6),
                      line(l.inCallRate(rate), _pill, 25),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (grace != null || lowBalance)
          Positioned(
            left: 24,
            right: 24,
            top: 111 + dy,
            child: LowBalanceBanner(graceSeconds: grace, onAdd: onAddDiamonds),
          ),
        Positioned(
          left: cx - CallHalo.extentFor(84) / 2,
          top: _cy - CallHalo.extentFor(84) / 2 + my,
          child: CallHalo(photo: photo, radius: 84, rings: !reduced, dots: !reduced, semanticLabel: name),
        ),
        if (reconnecting)
          Positioned(
            left: cx - 84,
            top: _cy - 84 + my,
            child: Container(
              width: 168,
              height: 168,
              decoration: BoxDecoration(color: AppColors.navy.withValues(alpha: 0.35), shape: BoxShape.circle),
              child: const Center(child: FrnduSpinner(color: AppColors.white, radius: 16)),
            ),
          ),
        // The frame centres the name on x 184 (11 px left of the centre) and puts the 26 px badge
        // at x 226 (31 px right of the centre).
        Positioned(
          left: 0,
          right: 2 * 11,
          top: _cy + my,
          child: Center(child: line(name, _name, 160, align: TextAlign.center)),
        ),
        if (verified)
          Positioned(
            left: cx + 31,
            top: _cy + 140 + my,
            child: const LucideIcon(LucideGlyph.badgeCheck, size: 26, color: AppColors.blue),
          ),
        Positioned(
          left: 24,
          right: 24,
          top: _cy + my,
          child: Semantics(
            liveRegion: reconnecting || hostMuted,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hostMuted)
                  const Padding(
                    padding: EdgeInsets.only(top: 174, right: 6),
                    child: LucideIcon(LucideGlyph.micOff, size: 18, color: AppColors.coral),
                  ),
                Flexible(child: line(sub, _sub, 188, color: hostMuted ? AppColors.coral : null)),
              ],
            ),
          ),
        ),
        if (bluetooth)
          Positioned(
            left: 0,
            right: 0,
            top: _cy + 204 + my,
            child: Center(
              child: SizedBox(
                height: 32,
                child: Glass(
                  radius: 16,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 7),
                          child: LucideIcon(LucideGlyph.bluetooth, size: 18, color: AppColors.navy),
                        ),
                        const SizedBox(width: 6),
                        line(l.inCallBluetooth, _pill, 21),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: cx - 150,
          width: 300,
          top: _cy + (bluetooth ? 272 : 256) - Waveform.height / 2 + my,
          // `g-wave` fades each 3.5 px bar to 60% at its sides: about 87% Blue on average.
          child: Waveform(live: !reduced && !reconnecting, color: AppColors.blue.withValues(alpha: 0.87)),
        ),
        if (upgrade case final upgrade?)
          Positioned(
            left: 24,
            right: 24,
            bottom: f.size.height - (730 - 40 + by) + 16,
            child: Center(child: upgrade),
          ),
        // The controls are centred at x 96, 195 and 294: 99 px either side of the centre.
        Positioned(
          left: cx - 99 - 50,
          top: 730 - 32 + by,
          child: CallButton(
            glyph: media.muted ? LucideGlyph.micOff : LucideGlyph.mic,
            label: media.muted ? l.inCallMuted : l.inCallMute,
            kind: media.muted ? CallButtonKind.on : CallButtonKind.glass,
            onPressed: ending ? null : onMute,
          ),
        ),
        Positioned(
          left: cx - 50,
          top: 730 - 40 + by,
          child: CallButton(
            glyph: LucideGlyph.phoneOff,
            label: l.inCallEndCall,
            kind: CallButtonKind.end,
            diameter: 80,
            labelColor: AppColors.navy,
            loading: ending,
            onPressed: onEnd,
          ),
        ),
        Positioned(
          left: cx + 99 - 50,
          top: 730 - 32 + by,
          child: CallButton(
            glyph: LucideGlyph.volume2,
            label: l.inCallSpeaker,
            kind: media.route == AudioRoute.speaker ? CallButtonKind.on : CallButtonKind.glass,
            onPressed: ending ? null : onSpeaker,
          ),
        ),
      ],
    );
  }
}
