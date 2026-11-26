import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/camera/camera_viewfinder.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// Live front-camera capture view (heading, circular viewfinder, shutter) used for profile
/// avatar capture on screen 06.
class LiveCameraView extends StatelessWidget {
  const LiveCameraView({
    super.key,
    required this.preview,
    required this.shutterEnabled,
    required this.onBack,
    required this.onShutter,
  });

  final Widget? preview;
  final bool shutterEnabled;
  final VoidCallback onBack;
  final VoidCallback onShutter;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final padding = MediaQuery.paddingOf(context);
    final top = padding.top;
    return DilkiBackground(
      child: LayoutBuilder(
        builder: (context, c) {
          final cx = c.maxWidth / 2;
          return Stack(
            children: [
              Positioned(
                left: 24,
                right: 24,
                top: top + 64,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: FText(l.livePhotoCameraTitle, style: AppText.h2, align: TextAlign.center),
                    ),
                    const SizedBox(height: 4),
                    FText(l.livePhotoCameraBody, style: AppText.body, align: TextAlign.center),
                  ],
                ),
              ),
              Positioned(
                left: cx - CameraViewfinder.size / 2,
                top: top + 283 - CameraViewfinder.size / 2,
                child: CameraViewfinder(content: preview),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: padding.bottom + 44,
                child: Center(
                  child: _Shutter(enabled: shutterEnabled, onTap: onShutter, label: l.livePhotoShutter),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: padding.top,
                child: DilkiTopBar(
                  leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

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
