import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/host_dashboard_theme.dart';
import 'package:flutter/widgets.dart';

/// The Dilki canvas: Cream with the blurred Blue cloud (top right) and Coral cloud
/// (bottom left), as `blobs()` draws them in every Cream frame. Client update 21 Oct:
/// Blue 50% (soft shape 30%), Coral 35% (soft shape 17%).
///
/// Geometry is in the 390 x 844 frame space; the Blue cloud is anchored to the right edge and
/// the Coral cloud to the bottom edge, so other screen sizes keep the same corners.
class DilkiBackground extends StatelessWidget {
  const DilkiBackground({super.key, this.child}) : dashboard = false;
  const DilkiBackground.dashboard({super.key, this.child}) : dashboard = true;

  final bool dashboard;

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    // A page inside the shared back frame uses that frame's full-screen canvas.
    // Painting another cloud here would restart its geometry below the header.
    if (context.dependOnInheritedWidgetOfExactType<_DilkiCanvas>() != null) {
      return child ?? const SizedBox.shrink();
    }
    return _DilkiCanvas(
      child: CustomPaint(painter: dashboard ? const DashboardCloudPainter() : const CloudPainter(), child: child),
    );
  }
}

class _DilkiCanvas extends InheritedWidget {
  const _DilkiCanvas({required super.child});

  @override
  bool updateShouldNotify(_DilkiCanvas oldWidget) => false;
}

class CloudPainter extends CustomPainter {
  const CloudPainter();

  static final Path _blueMain = Path()
    ..moveTo(210, -40)
    ..cubicTo(200, 40, 240, 96, 286, 120)
    ..cubicTo(330, 142, 336, 210, 380, 250)
    ..lineTo(460, 260)
    ..lineTo(460, -40)
    ..close();
  static final Rect _blueSoft = Rect.fromCenter(center: const Offset(372, 70), width: 180, height: 220);
  static final Path _blueArc = Path()
    ..moveTo(300, -10)
    ..cubicTo(292, 70, 330, 150, 400, 196);

  static final Path _coralMain = Path()
    ..moveTo(-60, 560)
    ..cubicTo(20, 560, 80, 620, 110, 690)
    ..cubicTo(130, 740, 170, 800, 200, 900)
    ..lineTo(-60, 900)
    ..close();
  static final Rect _coralSoft = Rect.fromCenter(center: const Offset(0, 760), width: 220, height: 240);
  static final Path _coralArc = Path()
    ..moveTo(-10, 640)
    ..cubicTo(60, 660, 100, 720, 112, 800);

  // SVG filter regions of the two blurred groups (x -50% .. +200% of the group bbox).
  static const Rect _blueRegion = Rect.fromLTRB(79.5, -190, 589.5, 410);
  static const Rect _coralRegion = Rect.fromLTRB(-265, 390, 355, 1070);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.cream);
    final blur = Paint()
      ..imageFilter = ui.ImageFilter.blur(
        sigmaX: AppShadows.blurXl,
        sigmaY: AppShadows.blurXl,
        tileMode: TileMode.decal,
      );

    canvas.save();
    canvas.translate(size.width - 390, 0);
    canvas.saveLayer(_blueRegion, blur);
    canvas.drawPath(_blueMain, Paint()..color = AppColors.blue.withValues(alpha: 0.50));
    canvas.drawOval(_blueSoft, Paint()..color = AppColors.blue.withValues(alpha: 0.30));
    canvas.restore();
    canvas.drawPath(_blueArc, _arcPaint(0.75));
    canvas.restore();

    canvas.save();
    canvas.translate(0, size.height - 844);
    canvas.saveLayer(_coralRegion, blur);
    canvas.drawPath(_coralMain, Paint()..color = AppColors.coral.withValues(alpha: 0.35));
    canvas.drawOval(_coralSoft, Paint()..color = AppColors.coral.withValues(alpha: 0.17));
    canvas.restore();
    canvas.drawPath(_coralArc, _arcPaint(0.6));
    canvas.restore();
  }

  static Paint _arcPaint(double alpha) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..color = AppColors.white.withValues(alpha: alpha);

  @override
  bool shouldRepaint(CloudPainter oldDelegate) => false;
}

class DashboardCloudPainter extends CustomPainter {
  const DashboardCloudPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = HostDashboardColors.cream);
    final blue = Rect.fromLTWH(size.width - 175, -90, 330, 390);
    // Image filters keep the same cloud when the drawer clips this full-screen
    // canvas. Mask-filter oval blurs change near the panel's narrower clip.
    canvas.drawOval(
      blue,
      Paint()
        ..color = HostDashboardColors.blueCloud.withValues(alpha: 0.86)
        ..imageFilter = ui.ImageFilter.blur(sigmaX: 46, sigmaY: 46, tileMode: TileMode.decal),
    );
    final coral = Rect.fromLTWH(-145, size.height - 330, 260, 460);
    canvas.drawOval(
      coral,
      Paint()
        ..color = HostDashboardColors.coral.withValues(alpha: 0.95)
        ..imageFilter = ui.ImageFilter.blur(sigmaX: 45, sigmaY: 45, tileMode: TileMode.decal),
    );
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = HostDashboardColors.white.withValues(alpha: 0.7);
    final top = Path()
      ..moveTo(size.width - 77, -20)
      ..cubicTo(size.width - 80, 80, size.width - 30, 145, size.width + 25, 174);
    canvas.drawPath(top, arc);
    final bottom = Path()
      ..moveTo(-35, size.height - 190)
      ..cubicTo(20, size.height - 155, 55, size.height - 105, 62, size.height + 15);
    canvas.drawPath(bottom, arc..color = HostDashboardColors.white.withValues(alpha: 0.48));
  }

  @override
  bool shouldRepaint(DashboardCloudPainter oldDelegate) => false;
}
