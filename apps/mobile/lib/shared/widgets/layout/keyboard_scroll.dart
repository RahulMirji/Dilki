import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Scrolls [controller] so the widget of [target] sits [gap] px below the top of the
/// viewport (the Keyboard-Open frames: 02 puts the field 48 px down, 03 the title 2 px).
void scrollTargetToTop(ScrollController controller, GlobalKey target, {double gap = 0, bool animate = true}) {
  final box = target.currentContext?.findRenderObject();
  if (box is! RenderBox || !controller.hasClients) return;
  final viewport = RenderAbstractViewport.maybeOf(box);
  if (viewport == null) return;
  final position = controller.position;
  final to = (viewport.getOffsetToReveal(box, 0).offset - gap).clamp(
    position.minScrollExtent,
    position.maxScrollExtent,
  );
  if (animate) {
    unawaited(controller.animateTo(to, duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic));
  } else {
    controller.jumpTo(to);
  }
}

/// Calls [onOpened] once after each time the keyboard opens, after layout.
class KeyboardOpenedNotifier {
  bool _open = false;

  void update(BuildContext context, VoidCallback onOpened) {
    final open = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (open && !_open) WidgetsBinding.instance.addPostFrameCallback((_) => onOpened());
    _open = open;
  }
}
