import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/camera/live_camera.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/live_photo_controller.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/live_photo_viewfinder.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/art/decor.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/icon_box.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// 06A Live Photo, drawn from its inputs (see `LivePhotoScreen` for the wiring). Positions
/// follow the frames (`s06a()` in `_gen/screens_i.py`): the content hangs from the top bar,
/// the shutter and the actions sit on the bottom inset.
class LivePhotoView extends StatelessWidget {
  const LivePhotoView({
    super.key,
    required this.step,
    required this.introPhoto,
    required this.preview,
    required this.photo,
    required this.face,
    required this.shutterEnabled,
    required this.progress,
    required this.skipping,
    required this.onBack,
    required this.onTakeLivePhoto,
    required this.onSkip,
    required this.onShutter,
    required this.onUsePhoto,
    required this.onRetake,
    required this.onTryAgain,
  });

  /// The camera step alone, for the avatar camera of 06: the camera heading, the viewfinder with
  /// the [preview], and the shutter. Nothing else of 06A shows.
  const LivePhotoView.camera({
    super.key,
    required this.preview,
    required this.shutterEnabled,
    required this.onBack,
    required this.onShutter,
  }) : step = LivePhotoStep.camera,
       introPhoto = null,
       photo = null,
       face = FacePresence.unknown,
       progress = 0,
       skipping = false,
       onTakeLivePhoto = _noop,
       onSkip = _noop,
       onUsePhoto = _noop,
       onRetake = _noop,
       onTryAgain = _noop;

  final LivePhotoStep step;

  /// The example photo in the Intro circle; null leaves the circle empty.
  final ImageProvider? introPhoto;

  /// The running camera (camera step); null while it starts or when it is off.
  final Widget? preview;

  /// The captured photo (review, uploading, failed).
  final ImageProvider? photo;
  final FacePresence face;
  final bool shutterEnabled;

  /// Share of the photo sent, 0 to 1 (uploading).
  final double progress;
  final bool skipping;

  /// Null hides the back button (while uploading).
  final VoidCallback? onBack;
  final VoidCallback onTakeLivePhoto;
  final VoidCallback onSkip;
  final VoidCallback onShutter;
  final VoidCallback onUsePhoto;
  final VoidCallback onRetake;
  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final padding = MediaQuery.paddingOf(context);
    return DilkiBackground(
      child: LayoutBuilder(
        builder: (context, c) {
          final cx = c.maxWidth / 2;
          return Stack(
            children: [
              if (step == LivePhotoStep.intro) ..._intro(l, padding, cx) else ..._camera(l, padding, cx),
              Positioned(
                left: 0,
                right: 0,
                top: padding.top,
                child: DilkiTopBar(
                  leading: onBack == null
                      ? null
                      : TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The intro hangs from the top bar and scrolls (on short screens) under it, running to the
  /// bottom of the screen behind its two buttons and ending 24 px above them.
  List<Widget> _intro(AppLocalizations l, EdgeInsets padding, double cx) {
    final example = introPhoto;
    // Frame y of the content under the top bar (status bar 47 + bar 56 = 103 on the frame).
    const y0 = DilkiTopBar.height;
    const actionsHeight = 56 + ActionArea.gap + 56;
    return [
      Positioned(
        left: 0,
        right: 0,
        top: padding.top + y0,
        bottom: 0,
        child: ClipRect(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.only(bottom: 24 + actionsHeight + ActionArea.bottomGap + padding.bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 333 - y0,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: cx - 110,
                        top: 93 - y0,
                        width: 220,
                        height: 220,
                        child: const CustomPaint(painter: _HaloPainter()),
                      ),
                      Positioned(left: cx - 80, top: 123 - y0, width: 160, height: 160, child: const Glass(radius: 80)),
                      Positioned(
                        left: cx - 68,
                        top: 135 - y0,
                        width: 136,
                        height: 136,
                        child: ClipOval(
                          child: ColoredBox(color: AppColors.blueTint, child: example == null ? null : _Photo(example)),
                        ),
                      ),
                      Positioned(left: cx + 45, top: 237 - y0, child: const _CameraBadge()),
                      Positioned(
                        left: cx - 77,
                        top: 121 - y0,
                        child: const Sparks(color: AppColors.blue),
                      ),
                      Positioned(
                        left: cx + 85,
                        top: 113 - y0,
                        child: const Sparks(color: AppColors.coral, flip: true),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: FText(l.livePhotoIntroTitle, style: AppText.h2, align: TextAlign.center),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 300),
                          child: FText(l.livePhotoIntroBody, style: AppText.body, align: TextAlign.center),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _Tip(glyph: LucideGlyph.scanFace, text: l.livePhotoTipLight),
                      const SizedBox(height: 8),
                      _Tip(glyph: LucideGlyph.eyeOff, text: l.livePhotoTipNoFilters),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: ActionArea(
          children: [
            DilkiButton(label: l.livePhotoTake, onPressed: onTakeLivePhoto),
            DilkiButton(label: l.livePhotoSkip, kind: DilkiButtonKind.ghost, onPressed: onSkip, loading: skipping),
          ],
        ),
      ),
    ];
  }

  List<Widget> _camera(AppLocalizations l, EdgeInsets padding, double cx) {
    final top = padding.top;
    final live = step == LivePhotoStep.camera;
    final noFace = live && face == FacePresence.missing;
    final shot = photo;
    final (title, sub) = switch (step) {
      LivePhotoStep.review || LivePhotoStep.failed => (l.livePhotoReviewTitle, l.livePhotoReviewBody),
      LivePhotoStep.uploading => (l.livePhotoSavingTitle, l.livePhotoSavingBody),
      LivePhotoStep.camera || LivePhotoStep.intro => (l.livePhotoCameraTitle, l.livePhotoCameraBody),
    };
    final Widget? actions = switch (step) {
      LivePhotoStep.review => ActionArea(
        children: [
          DilkiButton(label: l.livePhotoUse, onPressed: onUsePhoto),
          DilkiButton(label: l.livePhotoRetake, kind: DilkiButtonKind.ghost, onPressed: onRetake),
        ],
      ),
      LivePhotoStep.uploading => ActionArea(
        children: [UploadProgress(label: l.livePhotoSavingProgress((progress * 100).round()), fraction: progress)],
      ),
      LivePhotoStep.failed => ActionArea(
        children: [
          DilkiButton(label: l.livePhotoTryAgain, onPressed: onTryAgain),
          DilkiButton(label: l.livePhotoRetake, kind: DilkiButtonKind.ghost, onPressed: onRetake),
        ],
      ),
      LivePhotoStep.camera || LivePhotoStep.intro => null,
    };

    return [
      Positioned(
        left: 24,
        right: 24,
        top: top + 64,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: FText(title, style: AppText.h2, align: TextAlign.center),
            ),
            const SizedBox(height: 4),
            FText(sub, style: AppText.body, align: TextAlign.center),
          ],
        ),
      ),
      Positioned(
        left: cx - LivePhotoViewfinder.size / 2,
        top: top + 283 - LivePhotoViewfinder.size / 2,
        child: LivePhotoViewfinder(
          content: live ? preview : (shot == null ? null : _Photo(shot)),
          captured: !live,
          noFace: noFace,
        ),
      ),
      if (live && face == FacePresence.found)
        Positioned(
          left: 0,
          right: 0,
          top: top + 465,
          child: Center(child: _FaceFoundPill(label: l.livePhotoFaceFound)),
        ),
      if (noFace)
        Positioned(
          left: 24,
          right: 24,
          top: top + 465,
          child: PersistentBanner(message: l.livePhotoNoFace, variant: BannerVariant.warning),
        ),
      if (step == LivePhotoStep.failed)
        Positioned(
          left: 24,
          right: 24,
          top: top + 465,
          child: PersistentBanner(message: l.livePhotoUploadFailed, variant: BannerVariant.error),
        ),
      if (live)
        Positioned(
          left: 0,
          right: 0,
          bottom: padding.bottom + 44,
          child: Center(
            child: _Shutter(enabled: shutterEnabled, onTap: onShutter, label: l.livePhotoShutter),
          ),
        ),
      if (actions != null) Positioned(left: 0, right: 0, bottom: 0, child: actions),
    ];
  }
}

void _noop() {}

/// A photo covering its circle (`preserveAspectRatio="xMidYMid slice"`).
class _Photo extends StatelessWidget {
  const _Photo(this.image);

  final ImageProvider image;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: Image(image: image, fit: BoxFit.cover, filterQuality: FilterQuality.high, excludeFromSemantics: true),
  );
}

/// `g-halo` behind the Intro photo: Blue 20% in the centre to 0 at the edge.
class _HaloPainter extends CustomPainter {
  const _HaloPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(c, r, [
          AppColors.blue.withValues(alpha: 0.20),
          AppColors.blue.withValues(alpha: 0),
        ]),
    );
  }

  @override
  bool shouldRepaint(_HaloPainter oldDelegate) => false;
}

/// The camera badge on the Intro photo: a 44 px `g-blue` circle with its glow and a White
/// 22 px camera.
class _CameraBadge extends StatelessWidget {
  const _CameraBadge();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 44,
      child: CustomPaint(
        painter: _BadgePainter(),
        child: Center(child: LucideIcon(LucideGlyph.camera, size: 22, color: AppColors.white)),
      ),
    );
  }
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final circle = svgRRect(rect, size.width / 2);
    paintSvgShadow(canvas, circle, AppShadows.glowBlue, alphaFrom: AppGradients.blue);
    canvas.drawRRect(circle, Paint()..shader = AppGradients.blue.shader(rect));
  }

  @override
  bool shouldRepaint(_BadgePainter oldDelegate) => false;
}

/// An Intro tip: a frosted 56 px row (radius 20), a 40 px Blue Tint circle with the 20 px
/// icon at x 12, the Body Medium line on the baseline 33 from x 64.
class _Tip extends StatelessWidget {
  const _Tip({required this.glyph, required this.text});

  final LucideGlyph glyph;
  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Glass(
        radius: 20,
        child: Stack(
          children: [
            Positioned(left: 12, top: 8, child: IconBox(glyph, size: 40, iconSize: 20, radius: 20)),
            Positioned(
              left: 64,
              right: 16,
              top: 0,
              child: BaselineBox(
                baseline: 33,
                style: AppText.bodyMedium,
                child: FText(text, style: AppText.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Face found" under the viewfinder: a frosted 32 px pill (White 1 px rim, `sh-sm`) with
/// the Success check and label.
class _FaceFoundPill extends StatelessWidget {
  const _FaceFoundPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: label,
      excludeSemantics: true,
      child: CustomPaint(
        painter: const _GlassPillPainter(),
        child: SizedBox(
          height: 32,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 7),
                  child: LucideIcon(LucideGlyph.checkCircle, size: 18, color: AppColors.success),
                ),
                const SizedBox(width: 6),
                BaselineBox(
                  baseline: 21,
                  style: AppText.label,
                  child: FText(label, style: AppText.label, color: AppColors.success, maxLines: 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassPillPainter extends CustomPainter {
  const _GlassPillPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final pill = svgRRect(rect, size.height / 2);
    paintSvgShadow(canvas, pill, AppShadows.small, alphaFrom: AppGradients.glass);
    canvas.drawRRect(pill, Paint()..shader = AppGradients.glass.shader(rect));
    canvas.drawRRect(
      pill,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(_GlassPillPainter oldDelegate) => false;
}

/// The shutter (`shutter()`): an 80 px White 85% circle with a White rim and the card
/// shadow, a 60 px Blue disc with its glow (Disabled when off) and the White camera icon.
class _Shutter extends StatelessWidget {
  const _Shutter({required this.enabled, required this.onTap, required this.label});

  final bool enabled;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: enabled ? onTap : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: SizedBox.square(
          dimension: 80,
          child: CustomPaint(
            painter: _ShutterPainter(enabled: enabled),
            child: const Center(child: LucideIcon(LucideGlyph.camera, color: AppColors.white)),
          ),
        ),
      ),
    );
  }
}

class _ShutterPainter extends CustomPainter {
  const _ShutterPainter({required this.enabled});

  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = svgRRect(Rect.fromCircle(center: c, radius: 40), 40);
    paintSvgShadow(canvas, outer, AppShadows.card, alpha: 0.85);
    canvas.drawRRect(outer, Paint()..color = AppColors.white.withValues(alpha: 0.85));
    canvas.drawRRect(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.white,
    );
    final inner = svgRRect(Rect.fromCircle(center: c, radius: 30), 30);
    if (enabled) paintSvgShadow(canvas, inner, AppShadows.glowBlue);
    canvas.drawRRect(inner, Paint()..color = enabled ? AppColors.blue : AppColors.disabledButton);
  }

  @override
  bool shouldRepaint(_ShutterPainter old) => old.enabled != enabled;
}
