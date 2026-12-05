import 'dart:math' as math;

import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:flutter/widgets.dart';

/// Distributes spare viewport height between content sections. Sections retain
/// natural height, text reflows, and overflow scrolls on compact windows or large
/// text. Unlike a fixed-height canvas, no section is clipped to fit the screen.
class AdaptiveScrollBody extends StatelessWidget {
  const AdaptiveScrollBody({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.spacing = 16,
    this.controller,
    this.mainAxisAlignment = MainAxisAlignment.spaceBetween,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final double spacing;
  final ScrollController? controller;
  final MainAxisAlignment mainAxisAlignment;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final resolved = NavigationScrollInsets.padding(context, padding);
      return SingleChildScrollView(
        controller: controller,
        physics: const ClampingScrollPhysics(),
        padding: resolved,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.hasBoundedHeight ? math.max(0, constraints.maxHeight - resolved.vertical) : 0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: mainAxisAlignment,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: i == children.length - 1 ? 0 : spacing),
                  child: children[i],
                ),
            ],
          ),
        ),
      );
    },
  );
}
