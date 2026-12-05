import 'dart:async';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:flutter/material.dart';

/// The caret the frames draw: 2 x 22, radius 1, Blue. It blinks every 500 ms and starts
/// visible, so give it a new key when the text or the caret moves to restart the blink.
class BlinkingCaret extends StatefulWidget {
  const BlinkingCaret({super.key});

  static const double width = 2;
  static const double height = 22;

  @override
  State<BlinkingCaret> createState() => _BlinkingCaretState();
}

class _BlinkingCaretState extends State<BlinkingCaret> with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    // Tests that ask for a steady caret (frame parity) get one.
    if (!EditableText.debugDeterministicCursor) unawaited(_blink.repeat());
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _blink,
      builder: (context, _) => Opacity(
        opacity: _blink.value < 0.5 ? 1 : 0,
        child: Container(
          width: BlinkingCaret.width,
          height: BlinkingCaret.height,
          decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(1)),
        ),
      ),
    );
  }
}

/// Draws the caret of a single-line text field where the frames put it (`input_box()` in the
/// design generator): [top] px below the top of the text box and 2 px after the text before
/// the caret (at the text start when nothing is before it). The field itself runs with
/// `showCursor: false`; Flutter's own caret sits about 2.7 px higher and touches the glyphs.
///
/// Shown while [focusNode] has focus and the selection is collapsed. Place it in a [Stack]
/// over the text box with `clipBehavior: Clip.none` ([top] may be negative).
class FieldCaret extends StatelessWidget {
  const FieldCaret({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.style,
    required this.top,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final FStyle style;
  final double top;

  /// Gap between the text and the caret in the frames.
  static const double gap = 2;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([controller, focusNode]),
      builder: (context, _) {
        final value = controller.value;
        final selection = value.selection;
        if (!focusNode.hasFocus || !selection.isValid || !selection.isCollapsed) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, constraints) {
            final before = value.text.substring(0, selection.baseOffset.clamp(0, value.text.length));
            var x = 0.0;
            if (before.isNotEmpty) {
              final painter = TextPainter(
                text: TextSpan(text: before, style: style.textStyle()),
                strutStyle: style.strut,
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
                maxLines: 1,
              )..layout();
              x = painter.width + gap;
              painter.dispose();
            }
            // A field scrolls to keep the caret in view, so the caret never leaves its box.
            if (constraints.hasBoundedWidth) x = x.clamp(0, constraints.maxWidth - BlinkingCaret.width).toDouble();
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: x,
                  top: top,
                  child: IgnorePointer(child: BlinkingCaret(key: ValueKey(value))),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
