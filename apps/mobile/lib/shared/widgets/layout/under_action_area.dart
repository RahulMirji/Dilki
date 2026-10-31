import 'package:flutter/widgets.dart';

/// Scroll content that runs to the bottom edge of its box behind a bottom action area (an
/// [ActionArea] or any panel of the same kind), with the [actions] laid over it at the bottom.
///
/// The app has one background and the actions are transparent on it, so the content is not
/// clipped above them: it scrolls on behind them to the screen's bottom edge. [builder] gets
/// `endPadding`, the height of the [actions] plus [gap], to use as the scroll view's bottom
/// padding, so the end of the content can still scroll up to [gap] px above the first action.
/// The actions are measured before the content is built, so the padding is right on the first
/// frame and follows the actions when they change (a note appears, a button goes away).
///
/// ```dart
/// UnderActionArea(
///   actions: ActionArea(children: [FrnduButton(label: l.save, onPressed: onSave)]),
///   builder: (context, endPadding) => SingleChildScrollView(
///     padding: EdgeInsets.fromLTRB(24, 12, 24, endPadding),
///     child: form,
///   ),
/// )
/// ```
///
/// Taps on the actions go to them; taps in the gaps between them reach the content.
class UnderActionArea extends StatelessWidget {
  const UnderActionArea({super.key, required this.actions, required this.builder, this.gap = 16});

  /// Laid out at the full width, bottom-aligned, painted over the content.
  final Widget actions;

  /// The space between the end of the content (scrolled to its end) and the top of [actions].
  final double gap;

  /// Builds the content, which fills the whole box; `endPadding` is the [actions]' height plus [gap].
  final Widget Function(BuildContext context, double endPadding) builder;

  @override
  Widget build(BuildContext context) {
    return CustomMultiChildLayout(
      delegate: _UnderActionAreaLayout(),
      children: [
        LayoutId(
          id: _Slot.content,
          child: LayoutBuilder(
            builder: (context, constraints) =>
                builder(context, (constraints is _ContentConstraints ? constraints.actionsHeight : 0) + gap),
          ),
        ),
        LayoutId(id: _Slot.actions, child: actions),
      ],
    );
  }
}

enum _Slot { content, actions }

class _UnderActionAreaLayout extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    final actions = layoutChild(
      _Slot.actions,
      BoxConstraints(minWidth: size.width, maxWidth: size.width, maxHeight: size.height),
    );
    positionChild(_Slot.actions, Offset(0, size.height - actions.height));
    layoutChild(_Slot.content, _ContentConstraints(size, actions.height));
    positionChild(_Slot.content, Offset.zero);
  }

  @override
  bool shouldRelayout(_UnderActionAreaLayout oldDelegate) => false;
}

/// Tight constraints that also carry the actions' height to the content's [LayoutBuilder]
/// (the way [Scaffold] hands its body the height of the bottom widgets): the builder runs
/// again whenever that height changes.
class _ContentConstraints extends BoxConstraints {
  _ContentConstraints(super.size, this.actionsHeight) : super.tight();

  final double actionsHeight;

  @override
  bool operator ==(Object other) =>
      super == other && other is _ContentConstraints && other.actionsHeight == actionsHeight;

  @override
  int get hashCode => Object.hash(super.hashCode, actionsHeight);
}
