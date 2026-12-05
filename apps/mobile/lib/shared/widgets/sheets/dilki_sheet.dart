import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:flutter/material.dart';

/// Opens a Dilki bottom sheet: Navy 32% scrim, swipe or scrim tap to dismiss.
Future<T?> showDilkiSheet<T>(BuildContext context, {required WidgetBuilder builder, bool isDismissible = true}) {
  return showModalBottomSheet<T>(
    context: context,
    builder: builder,
    isScrollControlled: true,
    isDismissible: isDismissible,
    enableDrag: isDismissible,
    useSafeArea: false,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: AppColors.scrim,
    constraints: const BoxConstraints(),
    shape: const RoundedRectangleBorder(),
    clipBehavior: Clip.none,
  );
}

/// The sheet surface (`sheet()` in the design generator): Cream with the `sh-lg` shadow, White
/// at 72% and a White 1.2 px rim on top, top radius 24 and the 40 x 4 grab handle 8 px from
/// the top. [child] is laid out from the sheet top.
class DilkiSheet extends StatelessWidget {
  const DilkiSheet({super.key, required this.child, this.handle = true, this.shadow = true});

  final Widget child;
  final bool handle;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SheetPainter(shadow: shadow),
      child: Stack(
        children: [
          child,
          if (handle)
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.disabledButton, borderRadius: BorderRadius.circular(2)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SheetPainter extends CustomPainter {
  const _SheetPainter({required this.shadow});

  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    // The frame path runs to the bottom of the screen; extend it so overscroll never shows a gap.
    final rect = Rect.fromLTWH(0, 0, size.width, size.height + 200);
    final path = Path()
      ..addRRect(
        RRect.fromRectAndCorners(rect, topLeft: const Radius.circular(24), topRight: const Radius.circular(24)),
      );
    if (shadow) {
      final shadow = AppShadows.large;
      canvas.drawPath(
        path.shift(Offset(shadow.dx, shadow.dy)),
        Paint()
          ..color = shadow.color.withValues(alpha: shadow.opacity)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadow.sigma),
      );
    }
    canvas.drawPath(path, Paint()..color = AppColors.cream);
    canvas.drawPath(path, Paint()..color = AppColors.white.withValues(alpha: 0.72));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(_SheetPainter oldDelegate) => shadow != oldDelegate.shadow;
}
