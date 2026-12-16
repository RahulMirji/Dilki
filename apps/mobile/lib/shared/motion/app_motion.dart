import 'dart:async';

import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/widgets.dart';

/// Shared motion settings. Platform accessibility always takes priority.
abstract final class AppMotion {
  static const quick = Duration(milliseconds: 160);
  static const standard = Duration(milliseconds: 240);

  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.reduceMotion;

  static Duration duration(BuildContext context, [Duration value = standard]) =>
      reduced(context) ? Duration.zero : value;
}

/// Grow existing content from its original upper edge.
class InPlaceSize extends StatelessWidget {
  const InPlaceSize({super.key, required this.child, this.alignment = Alignment.topLeft});
  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => AppMotion.reduced(context)
      ? child
      : AnimatedSize(duration: AppMotion.standard, curve: Curves.easeOutCubic, alignment: alignment, child: child);
}

/// Paint-only press feedback; the original hit area and action timing stay intact.
class PressFeedback extends StatefulWidget {
  const PressFeedback({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  final _pointers = <int, Offset>{};

  void _pointer(PointerEvent event, bool down) {
    if (!widget.enabled) return;
    setState(() {
      if (down) {
        _pointers[event.pointer] = event.position;
      } else {
        _pointers.remove(event.pointer);
      }
    });
  }

  @override
  void didUpdateWidget(PressFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _pointers.clear();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (e) => _pointer(e, true),
    onPointerUp: (e) => _pointer(e, false),
    onPointerCancel: (e) => _pointer(e, false),
    onPointerMove: (e) {
      final start = _pointers[e.pointer];
      if (start != null && (start - e.position).distance > kTouchSlop) _pointer(e, false);
    },
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: widget.enabled && _pointers.isNotEmpty ? .975 : 1),
      duration: AppMotion.duration(context, AppMotion.quick),
      curve: widget.enabled && _pointers.isNotEmpty ? Curves.easeOutCubic : Curves.easeOutBack,
      builder: (_, scale, child) => Transform.scale(scale: scale, transformHitTests: false, child: child),
      child: widget.child,
    ),
  );
}

/// Retarget from the displayed value. Only the canonical value enters semantics.
/// Initial loads and changes of unit/scope render immediately.
class CountedValue extends StatefulWidget {
  const CountedValue({super.key, required this.value, required this.format, required this.builder, this.scope});
  final int value;
  final String Function(int) format;
  final Widget Function(String) builder;
  final Object? scope;

  @override
  State<CountedValue> createState() => _CountedValueState();
}

class _CountedValueState extends State<CountedValue> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: AppMotion.standard)..value = 1;
  late int _from = widget.value;
  late int _to = widget.value;

  int get _display => _controller.isCompleted
      ? _to
      : _from + ((_to - _from) * Curves.easeOutCubic.transform(_controller.value)).round();

  @override
  void didUpdateWidget(CountedValue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value && oldWidget.scope == widget.scope) return;
    _from = _display;
    _to = widget.value;
    if (oldWidget.scope != widget.scope || AppMotion.reduced(context)) {
      _controller.value = 1;
    } else {
      unawaited(_controller.forward(from: 0));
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
  Widget build(BuildContext context) => Semantics(
    label: widget.format(widget.value),
    excludeSemantics: true,
    child: AnimatedBuilder(animation: _controller, builder: (_, _) => widget.builder(widget.format(_display))),
  );
}

/// A secondary icon action reveals its existing label on long press or focus.
/// Its trailing edge stays fixed; ordinary taps still invoke the action at once.
class RevealAction extends StatefulWidget {
  const RevealAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    required this.decoration,
    required this.labelStyle,
  });
  final String label;
  final Widget icon;
  final VoidCallback? onTap;
  final Decoration decoration;
  final TextStyle labelStyle;

  @override
  State<RevealAction> createState() => _RevealActionState();
}

class _RevealActionState extends State<RevealAction> {
  Timer? _hide;
  bool _revealed = false, _focused = false;

  void _show() {
    _hide?.cancel();
    setState(() => _revealed = true);
  }

  void _scheduleHide() {
    _hide?.cancel();
    _hide = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _revealed = false);
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: widget.onTap != null,
    label: widget.label,
    onTap: widget.onTap,
    excludeSemantics: true,
    child: FocusableActionDetector(
      enabled: widget.onTap != null,
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onLongPress: widget.onTap == null ? null : _show,
        onLongPressEnd: widget.onTap == null ? null : (_) => _scheduleHide(),
        child: PressFeedback(
          enabled: widget.onTap != null,
          child: DecoratedBox(
            decoration: widget.decoration,
            child: InPlaceSize(
              alignment: Alignment.centerRight,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .55),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_revealed || _focused)
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 14),
                          child: Text(
                            widget.label,
                            style: widget.labelStyle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    SizedBox.square(dimension: 48, child: Center(child: widget.icon)),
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
