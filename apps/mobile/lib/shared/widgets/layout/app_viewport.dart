import 'dart:math' as math;
import 'dart:ui' show DisplayFeature;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:flutter/widgets.dart';

/// The app-wide coordinate space around the Navigator, including its overlays.
///
/// The existing design uses 390 × 844 logical pixels. Wider, taller phones get a
/// proportionally roomier UI, capped at 1.25×. Compact windows keep native sizing
/// and reflow instead of shrinking touch targets. Tablet windows center a readable
/// 600 dp pane. Every route, drawer, sheet and dialog receives matching constraints,
/// MediaQuery dimensions, safe areas, keyboard insets and pixel density.
class AppViewport extends StatelessWidget {
  const AppViewport({super.key, required this.child});

  final Widget child;
  static const referenceSize = Size(390, 844);
  static const maxPaneWidth = 600.0;
  static const maxScale = 1.25;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.hasBoundedWidth ? constraints.maxWidth : media.size.width,
          constraints.hasBoundedHeight ? constraints.maxHeight : media.size.height,
        );
        final width = math.min(size.width, maxPaneWidth);
        final scale = math.min(width / referenceSize.width, size.height / referenceSize.height).clamp(1.0, maxScale);
        final logicalSize = Size(width / scale, size.height / scale);
        final side = (size.width - width) / 2;
        EdgeInsets insets(EdgeInsets value) => EdgeInsets.fromLTRB(
          math.max(0, value.left - side) / scale,
          value.top / scale,
          math.max(0, value.right - side) / scale,
          value.bottom / scale,
        );
        final pane = Rect.fromLTWH(side, 0, width, size.height);
        final adapted = media.copyWith(
          size: logicalSize,
          devicePixelRatio: media.devicePixelRatio * scale,
          padding: insets(media.padding),
          viewPadding: insets(media.viewPadding),
          viewInsets: insets(media.viewInsets),
          systemGestureInsets: insets(media.systemGestureInsets),
          displayFeatures: [
            for (final feature in media.displayFeatures)
              if (feature.bounds.overlaps(pane))
                DisplayFeature(
                  bounds: Rect.fromLTRB(
                    (feature.bounds.intersect(pane).left - side) / scale,
                    feature.bounds.intersect(pane).top / scale,
                    (feature.bounds.intersect(pane).right - side) / scale,
                    feature.bounds.intersect(pane).bottom / scale,
                  ),
                  type: feature.type,
                  state: feature.state,
                ),
          ],
        );
        final content = Center(
          child: SizedBox(
            width: width,
            height: size.height,
            child: ClipRect(
              child: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(
                  width: logicalSize.width,
                  height: logicalSize.height,
                  child: MediaQuery(data: adapted, child: child),
                ),
              ),
            ),
          ),
        );
        // Routes own their canvas. Neutral tablet margins avoid restarting their arcs.
        return side > 0 ? ColoredBox(color: AppColors.cream, child: content) : content;
      },
    );
  }
}
