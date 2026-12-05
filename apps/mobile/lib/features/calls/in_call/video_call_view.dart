import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/low_balance/low_balance_widgets.dart';
import 'package:dilki_mobile/features/calls/widgets/call_design.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// What 19 draws in the middle of the call, besides the banners.
enum VideoCenter { none, reconnecting, weak }

/// Full-bleed remote video with floating header, local preview and call controls.
/// Media and moderation state remain caller-owned; this view never simulates video.
class VideoCallView extends StatefulWidget {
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
    required this.onDismissWeak,
    this.onSpeaker,
    this.onMinimize,
    this.ending = false,
  });

  final String name;
  final bool verified;

  /// The authoritative elapsed call time, such as "03:25".
  final String timer;

  /// Diamonds per minute this user pays; null on the host's side (no ticker).
  final int? rate;
  final CallMediaState media;

  /// The full-bleed poster while a remote video surface is unavailable.
  final ImageProvider? remotePhoto;

  /// The other side's profile photo when their camera is off.
  final ImageProvider? remoteAvatar;
  final ImageProvider? localPhoto;
  final String? localInitial;
  final Widget? remoteVideo;
  final Widget? localVideo;
  final VideoCenter center;
  final int? graceSeconds;

  /// The recharge sheet is open: the countdown banner states the balance too.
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
  final VoidCallback? onSpeaker;
  final VoidCallback? onMinimize;

  /// Closes the weak-connection card without pretending the mode changed.
  final VoidCallback onDismissWeak;

  @override
  State<VideoCallView> createState() => _VideoCallViewState();
}

class _VideoCallViewState extends State<VideoCallView> {
  bool _chromeVisible = true;
  bool _localIsMain = false;

  void _toggleChrome() => setState(() => _chromeVisible = !_chromeVisible);
  void _swapVideos() => setState(() => _localIsMain = !_localIsMain);

  Widget _surface({required bool local, bool preview = false}) {
    final l = AppLocalizations.of(context);
    final cameraOn = local ? widget.media.cameraOn : widget.media.remoteCameraOn;
    final faceVisible = local ? widget.media.ownFaceVisible : widget.media.remoteFaceVisible;
    final name = local ? widget.localInitial ?? l.videoCallSelfPreview : widget.name;
    final photo = local ? widget.localPhoto : widget.remoteAvatar;
    if (!cameraOn) {
      if (preview) {
        return ColoredBox(
          color: AppColors.creamSurface,
          child: Center(
            child: CallAvatar(name: name, photo: photo, diameter: 56),
          ),
        );
      }
      return DilkiBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: CallIdentity(
              name: name,
              photo: photo,
              verified: !local && widget.verified,
              speaking: !local && widget.media.remoteSpeaking && widget.center == VideoCenter.none,
              status: FText(
                local ? l.inCallStartVideo : l.inCallRemoteCameraOff(widget.name),
                style: AppText.body,
                color: AppColors.slate,
                align: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }
    return _VideoSurface(
      photo: local ? widget.localPhoto : widget.remotePhoto,
      video: local ? widget.localVideo : widget.remoteVideo,
      blurred: !faceVisible,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final noFace = !widget.media.remoteFaceVisible && widget.media.remoteCameraOn;
    final rate = widget.rate;
    final Widget? banner = widget.graceSeconds != null || widget.lowBalance
        ? LowBalanceBanner(
            graceSeconds: widget.graceSeconds,
            sheetOpen: widget.graceSheetOpen,
            onAdd: widget.onAddDiamonds,
          )
        : !widget.media.ownFaceVisible
        ? PersistentBanner(
            message: l.inCallOwnFaceHidden(widget.name),
            variant: BannerVariant.warning,
            glyph: LucideGlyph.scanFace,
          )
        : widget.media.screenRecording
        ? PersistentBanner(message: l.inCallRecording(widget.name), variant: BannerVariant.info)
        : null;
    return ColoredBox(
      color: AppColors.navy,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: _chromeVisible ? l.callHideControls : l.callShowControls,
            onTap: _toggleChrome,
            child: GestureDetector(
              key: const ValueKey('call-main-video'),
              behavior: HitTestBehavior.opaque,
              onTap: _toggleChrome,
              child: _surface(local: _localIsMain),
            ),
          ),
          if (_chromeVisible)
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.navy.withValues(alpha: 0.65),
                      AppColors.navy.withValues(alpha: 0.50),
                      AppColors.navy.withValues(alpha: 0),
                      AppColors.navy.withValues(alpha: 0),
                      AppColors.navy.withValues(alpha: 0.20),
                    ],
                    stops: const [0, 0.20, 0.38, 0.72, 1],
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                if (_chromeVisible)
                  GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _toggleChrome,
                    child: CallPeerHeader(
                      key: const ValueKey('call-video-chrome'),
                      name: widget.name,
                      subtitle: rate == null ? widget.timer : '${widget.timer} · ${l.inCallRate(rate)}',
                      verified: widget.verified,
                      onMinimize: widget.onMinimize,
                      onSafety: widget.onShield,
                      overVideo: true,
                    ),
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final flipClearance = _chromeVisible && _localIsMain ? 60.0 : 0.0;
                      final preferred = _chromeVisible ? const Size(128, 216) : const Size(92, 156);
                      final scale = math.min(
                        1.0,
                        math.min(
                          (constraints.maxWidth - 32).clamp(0.0, double.infinity) / preferred.width,
                          (constraints.maxHeight - flipClearance - 24).clamp(0.0, double.infinity) / preferred.height,
                        ),
                      );
                      return Stack(
                        children: [
                          if (_chromeVisible && (widget.center != VideoCenter.none || noFace))
                            Positioned.fill(
                              child: Center(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                  child: widget.center == VideoCenter.reconnecting
                                      ? _ConnectionNotice(message: l.inCallReconnecting)
                                      : widget.center == VideoCenter.weak
                                      ? _WeakCard(onDismiss: widget.onDismissWeak)
                                      : _FaceNotice(name: widget.name),
                                ),
                              ),
                            ),
                          if (_chromeVisible && _localIsMain)
                            Positioned(
                              top: 12,
                              right: 16,
                              child: _FloatingAction(
                                key: const ValueKey('call-camera-flip'),
                                glyph: LucideGlyph.refreshCw,
                                label: l.inCallFlip,
                                onTap: widget.ending || !widget.media.cameraOn ? null : widget.onFlip,
                              ),
                            ),
                          Positioned(
                            right: 16,
                            bottom: 12,
                            width: preferred.width * scale,
                            height: preferred.height * scale,
                            child: Semantics(
                              button: true,
                              label: l.callSwapVideo,
                              value: _localIsMain ? widget.name : l.videoCallSelfPreview,
                              child: GestureDetector(
                                key: const ValueKey('call-picture-in-picture'),
                                behavior: HitTestBehavior.opaque,
                                onTap: _swapVideos,
                                child: _PictureInPicture(
                                  surface: _surface(local: !_localIsMain, preview: true),
                                  flip: _chromeVisible && !_localIsMain
                                      ? _FloatingAction(
                                          key: const ValueKey('call-camera-flip'),
                                          glyph: LucideGlyph.refreshCw,
                                          label: l.inCallFlip,
                                          onTap: widget.ending || !widget.media.cameraOn ? null : widget.onFlip,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                if (_chromeVisible && banner != null)
                  Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: banner),
                if (_chromeVisible)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: CallControls(
                      key: const ValueKey('call-video-controls'),
                      columns: 5,
                      showLabels: false,
                      overVideo: true,
                      actions: [
                        CallControlAction(
                          glyph: LucideGlyph.messageCircle,
                          label: l.inCallChat,
                          onPressed: widget.ending ? null : widget.onChat,
                        ),
                        CallControlAction(
                          glyph: widget.media.route == AudioRoute.bluetooth
                              ? LucideGlyph.bluetooth
                              : LucideGlyph.volume2,
                          label: l.callControlAudio,
                          selected: widget.media.route == AudioRoute.speaker,
                          onPressed: widget.ending ? null : widget.onSpeaker,
                        ),
                        CallControlAction(
                          glyph: widget.media.cameraOn ? LucideGlyph.video : LucideGlyph.videoOff,
                          label: widget.media.cameraOn ? l.inCallStopVideo : l.inCallStartVideo,
                          selected: !widget.media.cameraOn,
                          onPressed: widget.ending ? null : widget.onCamera,
                        ),
                        CallControlAction(
                          glyph: widget.media.muted ? LucideGlyph.micOff : LucideGlyph.mic,
                          label: widget.media.muted ? l.inCallUnmute : l.inCallMute,
                          selected: widget.media.muted,
                          onPressed: widget.ending ? null : widget.onMute,
                        ),
                        CallControlAction(
                          glyph: LucideGlyph.phoneOff,
                          label: l.callControlEnd,
                          destructive: true,
                          busy: widget.ending,
                          onPressed: widget.ending ? null : widget.onEnd,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The supplied video occupies the whole available surface. There is no fixed-height
/// crop, opaque bottom band, or header that reduces the remote participant's video.
class _VideoSurface extends StatelessWidget {
  const _VideoSurface({this.photo, this.video, this.blurred = false});
  final ImageProvider? photo;
  final Widget? video;
  final bool blurred;

  @override
  Widget build(BuildContext context) {
    final image = photo;
    final surface =
        video ??
        (image == null
            ? const ColoredBox(color: AppColors.navy)
            : Image(image: image, fit: BoxFit.cover, excludeFromSemantics: true, gaplessPlayback: true));
    return ExcludeSemantics(
      child: ClipRect(
        child: blurred
            ? ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: surface)
            : surface,
      ),
    );
  }
}

class _FloatingAction extends StatelessWidget {
  const _FloatingAction({super.key, required this.glyph, required this.label, required this.onTap});
  final LucideGlyph glyph;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox.square(
        dimension: 48,
        child: Glass(
          radius: 24,
          opacity: 0.92,
          child: Center(child: LucideIcon(glyph, color: onTap == null ? AppColors.disabledText : AppColors.navy)),
        ),
      ),
    ),
  );
}

/// Only presentation changes when the preview is tapped; the SDK room and tracks
/// stay owned by the existing media session. Hidden chrome leaves both feeds visible.
class _PictureInPicture extends StatelessWidget {
  const _PictureInPicture({required this.surface, required this.flip});
  final Widget surface;
  final Widget? flip;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.white.withValues(alpha: 0.85), width: 1.5),
      boxShadow: [BoxShadow(color: AppColors.navy.withValues(alpha: 0.16), blurRadius: 16, offset: const Offset(0, 6))],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16.5),
      child: Stack(
        fit: StackFit.expand,
        children: [
          surface,
          if (flip != null) Positioned(right: 4, top: 4, child: flip!),
        ],
      ),
    ),
  );
}

class _ConnectionNotice extends StatelessWidget {
  const _ConnectionNotice({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Glass(
      radius: 24,
      opacity: 0.94,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DilkiSpinner(color: AppColors.blue, radius: 16),
            const SizedBox(height: 16),
            FText(message, style: AppText.body, align: TextAlign.center),
          ],
        ),
      ),
    ),
  );
}

class _FaceNotice extends StatelessWidget {
  const _FaceNotice({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      child: Glass(
        radius: 24,
        opacity: 0.94,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LucideIcon(LucideGlyph.scanFace, size: 28, color: AppColors.blue),
              const SizedBox(height: 12),
              FText(l.inCallFaceHiddenTitle(name), style: AppText.h4, align: TextAlign.center),
              const SizedBox(height: 8),
              FText(l.inCallFaceHiddenBody(name), style: AppText.notice, align: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeakCard extends StatelessWidget {
  const _WeakCard({required this.onDismiss});
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Glass(
      radius: 24,
      opacity: 0.94,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(liveRegion: true, child: FText(l.inCallWeakTitle, style: AppText.h4)),
            const SizedBox(height: 16),
            DilkiButton(label: l.inCallWeakOk, kind: DilkiButtonKind.secondary, onPressed: onDismiss),
          ],
        ),
      ),
    );
  }
}
