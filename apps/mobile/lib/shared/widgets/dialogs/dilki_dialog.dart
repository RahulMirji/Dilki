import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/icon_box.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';

/// Opens a Dilki dialog over the Navy 32% scrim. With [barrierDismissible] false a tap on the
/// scrim does nothing (the frames' "scrim tap does not dismiss" dialogs); the system back
/// gesture still closes the dialog with a null result.
Future<T?> showDilkiDialog<T>(BuildContext context, {required WidgetBuilder builder, bool barrierDismissible = true}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierDismissible ? MaterialLocalizations.of(context).modalBarrierDismissLabel : null,
    barrierColor: AppColors.scrim,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    ),
  );
}

/// The dialog of the frames (`dialog()` in the design generator), centered on the screen with
/// 24 px side margins: radius 24, Cream with the `sh-lg` shadow under White at 75% and a White
/// 1.2 px rim, 24 px padding. An optional 48 px [icon] box and 16 px gap, the H3 [title],
/// 8 px, the Body [body], 24 px, then the [actions] (DilkiButtons) stacked 12 px apart.
class DilkiDialog extends StatelessWidget {
  const DilkiDialog({
    super.key,
    required this.title,
    required this.body,
    required this.actions,
    this.icon,
    this.iconColor = AppColors.blue,
    this.iconBackground = AppColors.blueTint,
  });

  final String title;
  final String body;
  final List<Widget> actions;
  final LucideGlyph? icon;

  /// The [icon] and its box fill: Blue on Blue Tint by default, Error on Coral Tint for danger dialogs.
  final Color iconColor;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final vertical = math.max(24.0, math.max(media.padding.top, media.padding.bottom));
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: vertical),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: title,
            child: CustomPaint(
              painter: const _DialogPainter(),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (icon != null) ...[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconBox(icon!, color: iconColor, background: iconBackground),
                        ),
                        const SizedBox(height: 16),
                      ],
                      FText(title, style: AppText.h3),
                      const SizedBox(height: 8),
                      FText(body, style: AppText.body),
                      const SizedBox(height: 24),
                      for (var i = 0; i < actions.length; i++) ...[if (i > 0) const SizedBox(height: 12), actions[i]],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DialogPainter extends CustomPainter {
  const _DialogPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = svgRRect(Offset.zero & size, 24);
    paintSvgShadow(canvas, rrect, AppShadows.large);
    canvas.drawRRect(rrect, Paint()..color = AppColors.cream);
    canvas.drawRRect(rrect, Paint()..color = AppColors.white.withValues(alpha: 0.75));
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(_DialogPainter oldDelegate) => false;
}
