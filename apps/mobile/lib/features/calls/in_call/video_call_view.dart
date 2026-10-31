import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/calls/in_call/call_media.dart';
import 'package:frndu_mobile/features/calls/low_balance/low_balance_widgets.dart';
import 'package:frndu_mobile/features/calls/widgets/call_frame.dart';
import 'package:frndu_mobile/features/calls/widgets/call_video_scene.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/avatar/avatar.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/feedback/spinner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// What 19 draws in the middle of the call, besides the banners.
enum VideoCenter { none, reconnecting, weak }

/// 19 Video Call, drawn from one state (`video_call()` in the design generator): the other
/// person full-bleed, the header (name, timer, per-minute charge), the shield button, your PiP,
/// an optional banner at y 259, the weak-connection card or the reconnecting spinner, and the
/// control panel. Overlays (22 sheet, 38, chat drawer, shield sheet) are stacked by the screen.
///
/// The header, shield, PiP and banner follow the top of the screen (the shield and PiP from the
/// right edge), the centre cards stay centred in the height and the control panel keeps its
/// distance from the bottom ([CallFrame]).
class VideoCallView extends StatelessWidget {
  const VideoCallView({
    super.key,
    required this.name,
    required this.verified,
    required this.timer,
    required this.rate,
    required this.media,
    required this.remotePhoto,
    required this.remoteAvatar,
    required this.localPhoto,
    required this.localInitial,
    this.remoteVideo,
    this.localVideo,
    this.center = VideoCenter.none,
    this.graceSeconds,
    this.graceSheetOpen = false,
    this.lowBalance = false,
    required this.onShield,
    required this.onMute,
    required this.onCamera,
    required this.onEnd,
    required this.onChat,
    required this.onFlip,
    required this.onAddDiamonds,
    required this.onSwitchAudio,
    required this.onKeepVideo,
    this.ending = false,
  });

  final String name;
  final bool verified;

  /// "03:25".
  final String timer;

  /// Diamonds per minute this user pays; null on the host's side (no ticker).
  final int? rate;
  final CallMediaState media;

  /// The full-bleed picture behind the call (the remote video's poster).
  final ImageProvider? remotePhoto;

  /// The other side's profile photo (the avatar when their camera is off).
  final ImageProvider? remoteAvatar;
  final ImageProvider? localPhoto;
  final String? localInitial;
  final Widget? remoteVideo;
  final Widget? localVideo;
  final VideoCenter center;
  final int? graceSeconds;

  /// The 22 sheet is open: the countdown banner states the balance too.
  final bool graceSheetOpen;
  final bool lowBalance;
  final bool ending;
  final VoidCallback onShield;
  final VoidCallback onMute;
  final VoidCallback onCamera;
  final VoidCallback onEnd;
  final VoidCallback onChat;
  final VoidCallback onFlip;
  final VoidCallback onAddDiamonds;
  final VoidCallback onSwitchAudio;
  final VoidCallback onKeepVideo;

  static const _name = FStyle(size: 20, weight: FontWeight.w700, lineHeight: 26);
  static const _meta = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 18);

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.navy,
    child: LayoutBuilder(builder: (context, c) => _build(context, CallFrame.of(context, c))),
  );

  Widget _build(BuildContext context, CallFrame f) {
    final l = AppLocalizations.of(context);
    final dy = f.top;
    final my = f.middle;
    final by = f.bottom;
    final remoteOff = !media.remoteCameraOn;
    final noFace = !media.remoteFaceVisible && !remoteOff;
    final dim = switch (center) {
      VideoCenter.reconnecting || VideoCenter.weak => 0.45,
      VideoCenter.none => noFace ? 0.15 : 0.0,
    };
    final grace = graceSeconds;
    final Widget? banner = grace != null || lowBalance
        ? LowBalanceBanner(graceSeconds: grace, sheetOpen: graceSheetOpen, onAdd: onAddDiamonds)
        : !media.ownFaceVisible
        ? PersistentBanner(
            message: l.inCallOwnFaceHidden(name),
            variant: BannerVariant.warning,
            glyph: LucideGlyph.scanFace,
          )
        : media.screenRecording
        ? PersistentBanner(message: l.inCallRecording(name), variant: BannerVariant.info)
        : null;

    return Stack(
      children: [
        Positioned.fill(
          child: remoteOff
              ? _RemoteCameraOff(name: name, photo: remoteAvatar)
              : CallVideoScene(photo: remotePhoto, video: remoteVideo, blur: noFace, dim: dim),
        ),
        Positioned(
          left: 24,
          right: 96,
          top: dy,
          child: _CallHeader(name: name, verified: verified, timer: timer, rate: rate),
        ),
        // x 318 and 270 on the frame: 24 px from the right edge.
        Positioned(
          right: 24,
          top: 55 + dy,
          child: _GlassIconButton(glyph: LucideGlyph.shield, label: l.inCallSafety, onTap: onShield),
        ),
        Positioned(
          right: 24,
          top: 115 + dy,
          child: _Pip(
            photo: localPhoto,
            video: localVideo,
            cameraOff: !media.cameraOn,
            initial: localInitial,
            blurred: !media.ownFaceVisible,
          ),
        ),
        if (banner != null) Positioned(left: 24, right: 24, top: 259 + dy, child: banner),
        if (noFace && center == VideoCenter.none)
          Positioned(
            left: 24,
            right: 24,
            top: 318 + my,
            child: _FaceNotice(name: name),
          ),
        if (center == VideoCenter.reconnecting)
          Positioned(
            left: 0,
            right: 0,
            top: 400 - 19 + my,
            child: Semantics(
              liveRegion: true,
              label: l.inCallReconnecting,
              excludeSemantics: true,
              child: Column(
                children: [
                  const FrnduSpinner(color: AppColors.white, radius: 18),
                  // The label's baseline is at y 450, 50 px under the spinner's centre (400).
                  SizedBox(
                    height: 40,
                    child: BaselineBox(
                      baseline: 31,
                      style: AppText.h4,
                      child: FText(l.inCallReconnecting, style: AppText.h4, color: AppColors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (center == VideoCenter.weak)
          Positioned(
            left: 24,
            right: 24,
            top: 330 + my,
            child: _WeakCard(onSwitchAudio: onSwitchAudio, onKeepVideo: onKeepVideo),
          ),
        Positioned(
          left: 16,
          right: 16,
          top: 680 + by,
          child: _Controls(
            muted: media.muted,
            cameraOff: !media.cameraOn,
            ending: ending,
            onMute: onMute,
            onCamera: onCamera,
            onEnd: onEnd,
            onChat: onChat,
            onFlip: onFlip,
          ),
        ),
      ],
    );
  }

  static Widget _line(String text, FStyle style, double baseline, {Color color = AppColors.white}) => BaselineBox(
    baseline: baseline,
    style: style,
    child: FText(text, style: style, color: color, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
}

/// `call_head()`: the name (20/700) on the baseline 84 with the Blue badge after it, then the
/// timer, a 1 px divider and the gem + "-80/min" (13/600) on the baseline 106. The frame places
/// the badge and ticker from estimated text widths, so they follow the measured text here with the
/// generator's gaps (badge 6 + 2, divider 6, gem 8, rate 4).
class _CallHeader extends StatelessWidget {
  const _CallHeader({required this.name, required this.verified, required this.timer, required this.rate});

  final String name;
  final bool verified;
  final String timer;
  final int? rate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rate = this.rate;
    return SizedBox(
      height: 116,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 90,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(child: VideoCallView._line(name, VideoCallView._name, 84)),
                if (verified)
                  const Padding(
                    padding: EdgeInsets.only(left: 9, top: 68),
                    child: LucideIcon(LucideGlyph.badgeCheck, size: 20, color: AppColors.blue),
                  ),
              ],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VideoCallView._line(timer, VideoCallView._meta, 16),
              if (rate != null) ...[
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 6),
                  child: Container(width: 1, height: 12, color: AppColors.white.withValues(alpha: 0.5)),
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 6, top: 4),
                  child: LucideIcon(LucideGlyph.gem, size: 14, color: AppColors.white),
                ),
                const SizedBox(width: 4),
                VideoCallView._line(l.inCallRate(rate), VideoCallView._meta, 16),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// A 48 px White 18% circle with a White 45% rim and a White icon (19 shield).
class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({required this.glyph, required this.label, required this.onTap});

  final LucideGlyph glyph;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.18),
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.white.withValues(alpha: 0.45)),
        ),
        child: Center(child: LucideIcon(glyph, color: AppColors.white)),
      ),
    ),
  );
}

/// Your camera, 96 x 128 at radius 20 with a White 85% 2 px rim (Warning when your face is not
/// detected and the other side sees you blurred). Camera off: your avatar on Navy.
class _Pip extends StatelessWidget {
  const _Pip({
    required this.photo,
    required this.video,
    required this.cameraOff,
    required this.initial,
    required this.blurred,
  });

  final ImageProvider? photo;
  final Widget? video;
  final bool cameraOff;
  final String? initial;
  final bool blurred;

  @override
  Widget build(BuildContext context) {
    final image = photo;
    Widget content;
    if (cameraOff) {
      content = ColoredBox(
        color: AppColors.navy,
        child: Center(child: FrnduAvatar(size: 48, initial: initial)),
      );
    } else {
      final picture =
          video ??
          (image == null
              ? const ColoredBox(color: AppColors.blueTint)
              : Image(image: image, fit: BoxFit.cover, excludeFromSemantics: true, gaplessPlayback: true));
      content = blurred
          ? Stack(
              fit: StackFit.expand,
              children: [
                // `blur_defs('blr-pip', 9)` over the Blue Tint fill: the SVG filter region is the picture
                // plus 10%, so the blur fades out at the edges and the tint shows through there.
                const ColoredBox(color: AppColors.blueTint),
                ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9, tileMode: TileMode.decal),
                  child: picture,
                ),
                ColoredBox(color: AppColors.navy.withValues(alpha: 0.3)),
                const Center(child: LucideIcon(LucideGlyph.scanFace, size: 32, color: AppColors.white)),
              ],
            )
          : ColoredBox(color: AppColors.blueTint, child: picture);
    }
    return ExcludeSemantics(
      child: SizedBox(
        width: 96,
        height: 128,
        // The frame's Navy 30% backing with the `sh-card` shadow, under the clipped picture; the rim on top.
        child: CustomPaint(
          painter: const _PipBackPainter(),
          foregroundPainter: _RimPainter(
            radius: 20,
            rim: (blurred ? AppColors.warning : AppColors.white).withValues(alpha: 0.85),
            width: 2,
          ),
          child: ClipRRect(borderRadius: BorderRadius.circular(20), child: content),
        ),
      ),
    );
  }
}

/// The other side turned the camera off: Navy, their 72 px avatar at y 380 and a 13/500 line,
/// centred in the screen's height ([CallFrame.middle]).
class _RemoteCameraOff extends StatelessWidget {
  const _RemoteCameraOff({required this.name, required this.photo});

  final String name;
  final ImageProvider? photo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const style = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 18);
    return ColoredBox(
      color: AppColors.navy,
      child: LayoutBuilder(
        builder: (context, c) {
          final dy = CallFrame.of(context, c).middle;
          return Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 380 - 36 + dy,
                child: Center(
                  child: FrnduAvatar(size: 72, image: photo, initial: name.isEmpty ? null : name.characters.first),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                top: dy,
                child: BaselineBox(
                  baseline: 444,
                  style: style,
                  child: FText(
                    l.inCallRemoteCameraOff(name),
                    style: style,
                    color: AppColors.white,
                    align: TextAlign.center,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// `face_notice()`: a frosted card (342 x 172, radius 24, 90%) with the scan-face disc, the H4 title
/// and a Notice line, over the blurred remote video.
class _FaceNotice extends StatelessWidget {
  const _FaceNotice({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      child: SizedBox(
        height: 172,
        child: Glass(
          radius: 24,
          opacity: 0.9,
          child: Column(
            children: [
              const SizedBox(height: 22),
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
                child: const Center(child: LucideIcon(LucideGlyph.scanFace, size: 28, color: AppColors.blue)),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: 294,
                child: FText(l.inCallFaceHiddenTitle(name), style: AppText.h4, align: TextAlign.center),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: 280,
                child: FText(l.inCallFaceHiddenBody(name), style: AppText.notice, align: TextAlign.center),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The weak-connection card: frosted, radius 24, the H4 question and two buttons 14 px apart that
/// share the card's width (140 px each on the 342 px frame card).
class _WeakCard extends StatelessWidget {
  const _WeakCard({required this.onSwitchAudio, required this.onKeepVideo});

  final VoidCallback onSwitchAudio;
  final VoidCallback onKeepVideo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      height: 156,
      child: Glass(
        radius: 24,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(liveRegion: true, child: FText(l.inCallWeakTitle, style: AppText.h4)),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: FrnduButton(label: l.inCallSwitchAudio, onPressed: onSwitchAudio),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: FrnduButton(label: l.inCallKeepVideo, kind: FrnduButtonKind.ghost, onPressed: onKeepVideo),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// `video_controls()`: the frosted dark panel (358 x 128, radius 32) with Mute, Video, the red End
/// Call, Chat and Flip, each with a 12 px White label under it. The panel spans the screen less
/// 16 px each side; End Call sits at its centre and the others keep their share of its width
/// (frame x 56, 126, 264, 334 on the 358 px panel).
class _Controls extends StatelessWidget {
  const _Controls({
    required this.muted,
    required this.cameraOff,
    required this.ending,
    required this.onMute,
    required this.onCamera,
    required this.onEnd,
    required this.onChat,
    required this.onFlip,
  });

  final bool muted;
  final bool cameraOff;
  final bool ending;
  final VoidCallback onMute;
  final VoidCallback onCamera;
  final VoidCallback onEnd;
  final VoidCallback onChat;
  final VoidCallback onFlip;

  static const _label = FStyle(size: 12, weight: FontWeight.w500, lineHeight: 16);
  static const _endLabel = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 16);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return LayoutBuilder(builder: (context, c) => _build(l, c.maxWidth));
  }

  Widget _build(AppLocalizations l, double width) {
    // The frame centre x of a control, mapped onto the panel (x 16 to 374 on the frame).
    double at(double frameX) => width / 2 + (frameX - 195) * width / 358;
    Widget small(double cx, LucideGlyph glyph, String label, bool on, VoidCallback onTap) => Positioned(
      left: at(cx) - 36,
      top: 0,
      width: 72,
      height: 128,
      child: Semantics(
        button: true,
        toggled: on,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                left: 10,
                top: 730 - 680 - 26,
                child: CustomPaint(
                  painter: _DiscPainter(on: on),
                  child: SizedBox.square(
                    dimension: 52,
                    child: Center(child: LucideIcon(glyph, size: 22, color: on ? AppColors.white : AppColors.navy)),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: BaselineBox(
                  baseline: 778 - 680,
                  style: _label,
                  child: FText(label, style: _label, color: AppColors.white, align: TextAlign.center),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return SizedBox(
      height: 128,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _RimPainter(
                radius: 32,
                fill: AppColors.navy.withValues(alpha: 0.35),
                rim: AppColors.white.withValues(alpha: 0.25),
                width: 1.2,
              ),
            ),
          ),
          small(56, muted ? LucideGlyph.micOff : LucideGlyph.mic, muted ? l.inCallUnmute : l.inCallMute, muted, onMute),
          small(
            126,
            cameraOff ? LucideGlyph.videoOff : LucideGlyph.video,
            cameraOff ? l.inCallStartVideo : l.inCallStopVideo,
            cameraOff,
            onCamera,
          ),
          small(264, LucideGlyph.messageCircle, l.inCallChat, false, onChat),
          small(334, LucideGlyph.camera, l.inCallFlip, false, onFlip),
          Positioned(
            left: at(195) - 40,
            top: 0,
            width: 80,
            height: 128,
            child: Semantics(
              button: true,
              label: l.inCallEndCall,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: ending ? null : onEnd,
                child: Stack(
                  children: [
                    Positioned(
                      left: 6,
                      top: 728 - 680 - 34,
                      child: CustomPaint(
                        painter: const _EndPainter(),
                        child: SizedBox.square(
                          dimension: 68,
                          child: Center(
                            child: ending
                                ? const FrnduSpinner(color: AppColors.white)
                                : const LucideIcon(LucideGlyph.phoneOff, size: 28, color: AppColors.white),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: BaselineBox(
                        baseline: 784 - 680,
                        style: _endLabel,
                        child: FText(
                          l.inCallEndCall,
                          style: _endLabel,
                          color: AppColors.white,
                          align: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// An optional fill and a stroke centred on the edge (SVG `stroke` on a rect), so a rim covers
/// half its width outside the shape as the frames draw it.
class _RimPainter extends CustomPainter {
  const _RimPainter({required this.radius, required this.rim, required this.width, this.fill});

  final double radius;
  final Color rim;
  final double width;
  final Color? fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = svgRRect(Offset.zero & size, radius);
    final f = fill;
    if (f != null) canvas.drawRRect(rrect, Paint()..color = f);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = rim,
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.rim != rim || old.fill != fill || old.width != width || old.radius != radius;
}

class _PipBackPainter extends CustomPainter {
  const _PipBackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = svgRRect(Offset.zero & size, 20);
    paintSvgShadow(canvas, rrect, AppShadows.card);
    canvas.drawRRect(rrect, Paint()..color = AppColors.navy.withValues(alpha: 0.3));
  }

  @override
  bool shouldRepaint(_PipBackPainter old) => false;
}

/// A small control disc: White 92%, or the `g-blue` gradient when the control is on.
class _DiscPainter extends CustomPainter {
  const _DiscPainter({required this.on});

  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = svgRRect(rect, size.width / 2);
    canvas.drawRRect(
      rrect,
      on
          ? (Paint()..shader = AppGradients.blue.shader(rect))
          : (Paint()..color = AppColors.white.withValues(alpha: 0.92)),
    );
  }

  @override
  bool shouldRepaint(_DiscPainter old) => old.on != on;
}

/// The End Call disc: Error red with the `gl-red` glow.
class _EndPainter extends CustomPainter {
  const _EndPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = svgRRect(Offset.zero & size, size.width / 2);
    paintSvgShadow(canvas, rrect, AppShadows.glowRed);
    canvas.drawRRect(rrect, Paint()..color = AppColors.error);
  }

  @override
  bool shouldRepaint(_EndPainter old) => false;
}
