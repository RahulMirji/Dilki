import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/calls/data/calls_models.dart';
import 'package:frndu_mobile/features/calls/incoming/incoming_countdown.dart';
import 'package:frndu_mobile/features/calls/widgets/call_button.dart';
import 'package:frndu_mobile/features/calls/widgets/call_frame.dart';
import 'package:frndu_mobile/features/calls/widgets/call_video_scene.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/art/art_assets.g.dart';
import 'package:frndu_mobile/shared/art/art_image.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/layout/action_area.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/pill.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// 18 Incoming Call, drawn from its inputs (`incoming()` in `_gen/screens_f.py`).
///
/// The brand and call kind follow the top of the screen; the name, badge, countdown and controls
/// sit on the Navy under the picture and keep their distance from the bottom ([CallFrame]),
/// centred on the screen's width.
class IncomingView extends StatelessWidget {
  const IncomingView({
    super.key,
    required this.call,
    required this.photo,
    required this.missed,
    required this.accepting,
    required this.failed,
    required this.countdown,
    required this.recharged,
    required this.onMessage,
    required this.onDecline,
    required this.onAccept,
    required this.onAudioOnly,
    required this.onBackToDashboard,
  });

  final CallSession call;

  /// The caller's photo (from the API), or null for the plain scene.
  final ImageProvider? photo;

  /// The countdown ran out (Auto-Declined).
  final bool missed;
  final bool accepting;

  /// Accept or Decline failed (toast).
  final bool failed;

  /// The ticking countdown ([IncomingCountdown]); a slot so goldens can draw a still one.
  final Widget countdown;

  /// The caller's recharge badge text ("Recharged 5,000+"), or null to hide it.
  final String? recharged;
  final VoidCallback onMessage;
  final VoidCallback onDecline;
  final VoidCallback onAccept;
  final VoidCallback onAudioOnly;
  final VoidCallback onBackToDashboard;

  static const _brand = FStyle(size: 18, weight: FontWeight.w700, lineHeight: 26, color: AppColors.white);
  static const _kind = FStyle(size: 15, weight: FontWeight.w500, lineHeight: 22, color: AppColors.white);
  static const _name = FStyle(
    size: 34,
    weight: FontWeight.w700,
    lineHeight: 42,
    letterSpacing: -0.6,
    color: AppColors.white,
  );
  static const _missedTitle = FStyle(size: 16, weight: FontWeight.w700, lineHeight: 22, color: AppColors.white);
  static const _callLabel = FStyle(size: 14, weight: FontWeight.w500, lineHeight: 20, color: AppColors.white);

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, c) => _build(context, CallFrame.of(context, c)));

  Widget _build(BuildContext context, CallFrame f) {
    final l = AppLocalizations.of(context);
    final dy = f.top;
    final by = f.bottom;
    final cx = f.cx;
    final video = call.kind == CallKind.video;
    final badge = recharged;
    const logo = ArtAssets.logoMark;
    // The frame draws the mark 40 wide; the art is exported at 168.
    const logoScale = 40 / 168;

    Widget line(String text, FStyle style, double baseline, {TextAlign align = TextAlign.start}) => BaselineBox(
      baseline: baseline,
      style: style,
      child: FText(text, style: style, align: align, maxLines: 1, overflow: TextOverflow.ellipsis),
    );

    final children = <Widget>[
      Positioned.fill(
        child: CallVideoScene(photo: photo, blur: missed, dim: missed ? 0.35 : 0),
      ),
      Positioned(
        left: 44 + logo.dx * logoScale,
        top: 78 + dy + logo.dy * logoScale,
        width: logo.width * logoScale,
        height: logo.height * logoScale,
        child: const FittedBox(child: ArtImage(logo)),
      ),
      Positioned(left: 70, right: 24, top: dy, child: line(l.brandName, _brand, 84)),
      Positioned(
        left: 24,
        right: 24,
        top: dy,
        child: Semantics(liveRegion: true, child: line(video ? l.incomingVideoCall : l.incomingVoiceCall, _kind, 116)),
      ),
      Positioned(
        left: 24,
        right: 24,
        top: by,
        child: line(call.peer.name, _name, 560, align: TextAlign.center),
      ),
      if (badge != null)
        Positioned(
          left: 0,
          right: 0,
          top: 578 + by,
          child: Center(
            child: FrnduPill(
              label: badge,
              background: AppColors.white,
              foreground: AppColors.coral,
              glyph: LucideGlyph.gem,
              height: 28,
              opacity: 0.92,
            ),
          ),
        ),
    ];

    if (missed) {
      children.addAll([
        Positioned(
          left: 24,
          right: 24,
          top: by,
          child: Semantics(
            liveRegion: true,
            child: line(l.incomingAutoDeclined, _missedTitle, 644, align: TextAlign.center),
          ),
        ),
        Positioned(
          // 300 wide, centred.
          left: 45,
          right: 45,
          top: 656 + by,
          child: FText(l.incomingMissedBody, style: AppText.body, color: AppColors.white, align: TextAlign.center),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ActionArea(
            children: [FrnduButton(label: l.incomingBackToDashboard, onPressed: onBackToDashboard)],
          ),
        ),
      ]);
      return Stack(children: children);
    }

    // The frame's control centres (x 62, 154, 246, 334 for video; 92, 195, 298 for voice), from
    // the screen's centre.
    final xs = [
      for (final x in video ? const [62.0, 154.0, 246.0, 334.0] : const [92.0, 195.0, 298.0]) cx + x - 195,
    ];
    final cy = 732.0 + by;
    children.addAll([
      Positioned(left: cx - IncomingCountdown.width / 2, top: 624 + by, child: countdown),
      Positioned(
        left: xs[0] - 50,
        top: cy - 24,
        child: CallButton(
          glyph: LucideGlyph.messageSquare,
          label: l.callMessage,
          kind: CallButtonKind.dark,
          diameter: 48,
          labelStyle: CallButton.darkLabel,
          labelColor: AppColors.white,
          onPressed: accepting ? null : onMessage,
        ),
      ),
      Positioned(
        left: xs[1] - 50,
        top: cy - 36,
        child: CallButton(
          glyph: LucideGlyph.phoneOff,
          label: l.callDecline,
          kind: CallButtonKind.end,
          diameter: 72,
          labelStyle: _callLabel,
          labelColor: AppColors.white,
          onPressed: accepting ? null : onDecline,
        ),
      ),
      Positioned(
        left: xs[2] - 50,
        top: cy - 36,
        child: CallButton(
          glyph: video ? LucideGlyph.video : LucideGlyph.phone,
          label: accepting ? l.incomingAccepting : l.callAccept,
          kind: CallButtonKind.accept,
          diameter: 72,
          labelStyle: _callLabel,
          labelColor: AppColors.white,
          loading: accepting,
          onPressed: onAccept,
        ),
      ),
      if (video)
        Positioned(
          left: xs[3] - 50,
          top: cy - 24,
          child: CallButton(
            glyph: LucideGlyph.mic,
            label: l.callAudioOnly,
            kind: CallButtonKind.dark,
            diameter: 48,
            labelStyle: CallButton.darkLabel,
            labelColor: AppColors.white,
            onPressed: accepting ? null : onAudioOnly,
          ),
        ),
      if (failed)
        Positioned(
          left: 24,
          right: 24,
          top: 640 + by,
          child: FrnduToast(message: l.incomingActionFailed, glyph: LucideGlyph.alertCircle),
        ),
    ]);
    return Stack(children: children);
  }
}
