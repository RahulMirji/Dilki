import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// The shell declares whether the current page has floating tab navigation.
class NavigationBarScope extends InheritedWidget {
  const NavigationBarScope({super.key, required super.child});
  static bool present(BuildContext context) => context.dependOnInheritedWidgetOfExactType<NavigationBarScope>() != null;
  @override
  bool updateShouldNotify(NavigationBarScope oldWidget) => false;
}

/// Home's original scroll-responsive fade, shared by navigation-owned viewports.
/// Top: 12 px ramp, sigma 6, 45% mask. Bottom: sigma 20, following the visible tab bar.
class NavigationContent extends StatefulWidget {
  const NavigationContent({
    super.key,
    this.controller,
    required this.child,
    required this.topHeight,
    this.bottomNavigation,
  });

  final ScrollController? controller;
  final Widget child;
  final double topHeight;
  final bool? bottomNavigation;

  @override
  State<NavigationContent> createState() => _NavigationContentState();
}

class _NavigationContentState extends State<NavigationContent> {
  double get _topHeight => widget.topHeight;
  late double _topStrength;
  bool _updateScheduled = false;

  static double _strength(double offset) => (offset / 12).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _topStrength = _controllerStrength();
  }

  double _controllerStrength() {
    final controller = widget.controller;
    return _strength(
      controller == null
          ? 0
          : controller.hasClients
          ? controller.position.axisDirection == AxisDirection.up
                ? controller.position.maxScrollExtent - controller.offset
                : controller.offset - controller.position.minScrollExtent
          : controller.initialScrollOffset,
    );
  }

  @override
  void didUpdateWidget(NavigationContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _topStrength = _controllerStrength();
      // Scrollable may attach its existing position to the new controller later this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _update(_controllerStrength());
      });
    }
  }

  void _update(double strength) {
    if (strength == _topStrength) return;
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      _topStrength = strength;
      if (!_updateScheduled) {
        _updateScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _updateScheduled = false;
          if (mounted) setState(() {});
        });
      }
      return;
    }
    setState(() => _topStrength = strength);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _update(
        _strength(
          notification.metrics.axisDirection == AxisDirection.up
              ? notification.metrics.maxScrollExtent - notification.metrics.pixels
              : notification.metrics.pixels - notification.metrics.minScrollExtent,
        ),
      );
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final bottomHeight =
        MediaQuery.viewInsetsOf(context).bottom > 0 || !(widget.bottomNavigation ?? NavigationBarScope.present(context))
        ? 0.0
        : DilkiBottomNav.bottomGap(MediaQuery.paddingOf(context).bottom) + DilkiBottomNav.barHeight / 2;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
          _update(
            _strength(
              notification.metrics.axisDirection == AxisDirection.up
                  ? notification.metrics.maxScrollExtent - notification.metrics.pixels
                  : notification.metrics.pixels - notification.metrics.minScrollExtent,
            ),
          );
        }
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.white.withValues(alpha: 1 - _topStrength),
                    AppColors.white.withValues(alpha: 1 - _topStrength * 0.8),
                    AppColors.white,
                    AppColors.white,
                    AppColors.white.withValues(alpha: bottomHeight > 0 ? 0 : 1),
                  ],
                  stops: [
                    0,
                    math.min(_topHeight * 0.5 / bounds.height, 0.25),
                    math.min(_topHeight / bounds.height, 0.5),
                    1 - math.min(bottomHeight / bounds.height, 0.5),
                    1,
                  ],
                ).createShader(bounds),
                child: widget.child,
              ),
              if (_topStrength > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: _topHeight,
                  child: _BlurredEdge(top: true, strength: _topStrength * 0.45),
                ),
              if (bottomHeight > 0)
                Positioned(left: 0, right: 0, bottom: 0, height: bottomHeight, child: const _BlurredEdge(top: false)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlurredEdge extends StatelessWidget {
  const _BlurredEdge({required this.top, this.strength = 1});

  final bool top;
  final double strength;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ClipRect(
      child: BackdropFilter(
        key: ValueKey(top ? 'navigation-top-blur' : 'navigation-bottom-blur'),
        filter: ui.ImageFilter.blur(sigmaX: top ? 6 : 20, sigmaY: top ? 6 : 20),
        child: CustomPaint(
          painter: _EdgeBlurMaskPainter(top: top, strength: strength),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
}

class _EdgeBlurMaskPainter extends CustomPainter {
  const _EdgeBlurMaskPainter({required this.top, required this.strength});

  final bool top;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    // Mask inside the backdrop layer; an outer ShaderMask isolates its input and loses the blur.
    canvas.drawRect(
      bounds,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = LinearGradient(
          begin: top ? Alignment.topCenter : Alignment.bottomCenter,
          end: top ? Alignment.bottomCenter : Alignment.topCenter,
          colors: [
            AppColors.white.withValues(alpha: 0),
            AppColors.white.withValues(alpha: strength),
            if (!top) AppColors.white.withValues(alpha: strength),
            AppColors.white.withValues(alpha: 0),
          ],
          stops: top ? const [0, 0.35, 1] : const [0, 0.15, 0.65, 1],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_EdgeBlurMaskPainter oldDelegate) => top != oldDelegate.top || strength != oldDelegate.strength;
}

/// A fixed header and an overlapping content viewport, using Home's 40/60 geometry.
/// Header measurement keeps translated and enlarged headers inside their safe area.
class NavigationScrollFrame extends StatefulWidget {
  const NavigationScrollFrame({
    super.key,
    required this.header,
    required this.body,
    this.controller,
    this.headerTop,
    this.initialHeaderHeight = 56,
    this.bottomNavigation,
    this.overlays = const [],
  });
  final Widget header, body;
  final ScrollController? controller;
  final double? headerTop;
  final double initialHeaderHeight;
  final bool? bottomNavigation;
  final List<Widget> overlays;
  @override
  State<NavigationScrollFrame> createState() => _NavigationScrollFrameState();
}

class _NavigationScrollFrameState extends State<NavigationScrollFrame> {
  late double _headerHeight = widget.initialHeaderHeight;
  void _measure(Size size) {
    if ((size.height - _headerHeight).abs() < .1) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (size.height - _headerHeight).abs() >= .1) setState(() => _headerHeight = size.height);
    });
  }

  @override
  Widget build(BuildContext context) {
    final top = widget.headerTop ?? MediaQuery.paddingOf(context).top;
    final extent = top + _headerHeight, overlap = extent * .6;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          top: extent * .4,
          child: NavigationContent(
            controller: widget.controller,
            topHeight: overlap,
            bottomNavigation: widget.bottomNavigation,
            child: NavigationScrollInsets(top: overlap, child: widget.body),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: top,
          child: _HeaderMeasure(onSize: _measure, child: widget.header),
        ),
        ...widget.overlays,
      ],
    );
  }
}

/// Only the scrolling content receives the overlap, so it can pass behind the header.
class NavigationScrollInsets extends InheritedWidget {
  const NavigationScrollInsets({super.key, required this.top, required super.child});
  final double top;
  static double topOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NavigationScrollInsets>()?.top ?? 0;
  static EdgeInsets padding(BuildContext context, EdgeInsetsGeometry value) =>
      value.resolve(Directionality.of(context)) + EdgeInsets.only(top: topOf(context));
  @override
  bool updateShouldNotify(NavigationScrollInsets oldWidget) => top != oldWidget.top;
}

/// A vertical scroll view that reserves the shared header only before scrolling begins.
class NavigationScrollView extends StatelessWidget {
  const NavigationScrollView({
    super.key,
    required this.child,
    this.controller,
    this.padding = EdgeInsets.zero,
    this.physics,
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
    this.reverse = false,
  });
  final Widget child;
  final ScrollController? controller;
  final EdgeInsetsGeometry padding;
  final ScrollPhysics? physics;
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;
  final bool reverse;
  @override
  Widget build(BuildContext context) {
    final overlap = NavigationScrollInsets.topOf(context);
    if (overlap == 0 || reverse) {
      return SingleChildScrollView(
        controller: controller,
        physics: physics,
        reverse: reverse,
        keyboardDismissBehavior: keyboardDismissBehavior,
        padding: NavigationScrollInsets.padding(context, padding),
        child: NavigationScrollInsets(top: 0, child: child),
      );
    }
    // A transparent pinned sliver reports the header's obstruction to ensureVisible,
    // keyboard focus and accessibility. Content still paints behind the real header.
    return CustomScrollView(
      controller: controller,
      physics: physics,
      keyboardDismissBehavior: keyboardDismissBehavior,
      slivers: [
        SliverPersistentHeader(pinned: true, delegate: _HeaderObstruction(overlap)),
        SliverPadding(
          padding: padding,
          sliver: SliverToBoxAdapter(child: NavigationScrollInsets(top: 0, child: child)),
        ),
      ],
    );
  }
}

class _HeaderMeasure extends SingleChildRenderObjectWidget {
  const _HeaderMeasure({required this.onSize, required super.child});
  final ValueChanged<Size> onSize;
  @override
  RenderObject createRenderObject(BuildContext context) => _HeaderMeasureBox(onSize);
  @override
  void updateRenderObject(BuildContext context, _HeaderMeasureBox renderObject) => renderObject.onSize = onSize;
}

class _HeaderMeasureBox extends RenderProxyBox {
  _HeaderMeasureBox(this.onSize);
  ValueChanged<Size> onSize;
  Size? _previous;
  @override
  void performLayout() {
    super.performLayout();
    if (size != _previous) {
      _previous = size;
      onSize(size);
    }
  }
}

class _HeaderObstruction extends SliverPersistentHeaderDelegate {
  _HeaderObstruction(this.extent);
  final double extent;
  @override
  double get minExtent => extent;
  @override
  double get maxExtent => extent;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => const SizedBox.expand();
  @override
  bool shouldRebuild(_HeaderObstruction oldDelegate) => extent != oldDelegate.extent;
}
