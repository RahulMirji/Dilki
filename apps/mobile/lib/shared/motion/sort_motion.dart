import 'dart:async';

import 'package:dilki_mobile/shared/motion/app_motion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A bounded vertical list whose keyed rows keep their visual position on reorder.
/// Layout, painting, hit testing and semantics share the same interpolated offset.
class SortMotion extends StatefulWidget {
  const SortMotion({super.key, required this.children});
  final List<Widget> children;

  @override
  State<SortMotion> createState() => _SortMotionState();
}

class _SortMotionState extends State<SortMotion> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: AppMotion.standard)..value = 1;
  int _revision = 0;

  @override
  void didUpdateWidget(SortMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.children.map((e) => e.key).toList(), widget.children.map((e) => e.key).toList())) {
      _revision++;
      if (AppMotion.reduced(context)) {
        _controller.value = 1;
      } else {
        unawaited(_controller.forward(from: 0));
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (_, _) => _SortLayout(
      revision: _revision,
      progress: Curves.easeOutCubic.transform(_controller.value),
      children: widget.children,
    ),
  );
}

class _SortLayout extends MultiChildRenderObjectWidget {
  const _SortLayout({required this.revision, required this.progress, required super.children});
  final int revision;
  final double progress;

  @override
  _SortRender createRenderObject(BuildContext context) => _SortRender(revision, progress);

  @override
  void updateRenderObject(BuildContext context, _SortRender renderObject) => renderObject.update(revision, progress);
}

class _SortData extends ContainerBoxParentData<RenderBox> {
  Offset? from;
  Offset target = Offset.zero;
}

class _SortRender extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _SortData>, RenderBoxContainerDefaultsMixin<RenderBox, _SortData> {
  _SortRender(this._revision, this._progress);
  int _revision;
  double _progress;

  void update(int revision, double progress) {
    if (_revision != revision) {
      _revision = revision;
      var child = firstChild;
      while (child != null) {
        final data = child.parentData! as _SortData;
        data.from = data.offset;
        child = data.nextSibling;
      }
      markNeedsLayout();
    }
    _progress = progress;
    _offsets();
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  void _offsets() {
    var child = firstChild;
    while (child != null) {
      final data = child.parentData! as _SortData;
      data.offset = Offset.lerp(data.from ?? data.target, data.target, _progress)!;
      child = data.nextSibling;
    }
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SortData) child.parentData = _SortData();
  }

  @override
  void performLayout() {
    double y = 0;
    var child = firstChild;
    while (child != null) {
      child.layout(BoxConstraints.tightFor(width: constraints.maxWidth), parentUsesSize: true);
      final data = child.parentData! as _SortData;
      data.target = Offset(0, y);
      y += child.size.height;
      child = data.nextSibling;
    }
    size = constraints.constrain(Size(constraints.maxWidth, y));
    _offsets();
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final data = child.parentData! as _SortData;
    transform.translateByDouble(data.offset.dx, data.offset.dy, 0, 1);
  }
}
