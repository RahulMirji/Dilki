import 'dart:async';

import 'package:dilki_mobile/shared/motion/app_motion.dart';
import 'package:flutter/widgets.dart';

/// A brief exit and reversible re-entry for existing optimistic list operations.
/// Departing rows cannot receive input or expose stale accessibility actions.
class RecoveryList extends StatefulWidget {
  const RecoveryList({super.key, required this.children, required this.builder});
  final List<Widget> children;
  final Widget Function(List<Widget>) builder;

  @override
  State<RecoveryList> createState() => _RecoveryListState();
}

class _RecoveryListState extends State<RecoveryList> {
  late List<Widget> _rows = widget.children;
  Set<Key?> _entering = {};
  final _exits = <Key?, Timer>{};

  @override
  void dispose() {
    for (final timer in _exits.values) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      for (final timer in _exits.values) {
        timer.cancel();
      }
      _exits.clear();
      _rows = widget.children;
    }
  }

  @override
  void didUpdateWidget(RecoveryList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (AppMotion.reduced(context)) {
      for (final timer in _exits.values) {
        timer.cancel();
      }
      _exits.clear();
      _rows = widget.children;
      return;
    }
    final keys = widget.children.map((e) => e.key).toSet();
    for (final key in keys) {
      _exits.remove(key)?.cancel();
    }
    _entering = keys.difference(_rows.map((e) => e.key).toSet());
    final next = [...widget.children];
    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      if (!keys.contains(row.key)) {
        next.insert(i.clamp(0, next.length), row);
        _exits.putIfAbsent(
          row.key,
          () => Timer(AppMotion.quick, () {
            _exits.remove(row.key);
            if (mounted && !widget.children.any((e) => e.key == row.key)) {
              setState(() => _rows = _rows.where((e) => e.key != row.key).toList());
            }
          }),
        );
      }
    }
    _rows = next;
  }

  @override
  Widget build(BuildContext context) {
    final live = widget.children.map((e) => e.key).toSet();
    return widget.builder([
      for (final row in _rows)
        _RecoveringRow(
          key: ValueKey(('recovery', row.key)),
          entering: _entering.contains(row.key),
          present: live.contains(row.key),
          child: row,
        ),
    ]);
  }
}

class _RecoveringRow extends StatefulWidget {
  const _RecoveringRow({super.key, required this.present, required this.entering, required this.child});
  final bool present;
  final bool entering;
  final Widget child;

  @override
  State<_RecoveringRow> createState() => _RecoveringRowState();
}

class _RecoveringRowState extends State<_RecoveringRow> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: AppMotion.quick)
    ..value = !widget.present || widget.entering ? 0 : 1;

  @override
  void initState() {
    super.initState();
    if (widget.present && widget.entering) unawaited(_controller.forward());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.value = widget.present ? 1 : 0;
    }
  }

  @override
  void didUpdateWidget(_RecoveringRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.present == oldWidget.present) return;
    if (AppMotion.reduced(context)) {
      _controller.value = widget.present ? 1 : 0;
      return;
    }
    if (widget.present) {
      unawaited(_controller.forward());
    } else {
      unawaited(_controller.reverse());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !widget.present,
    child: ExcludeSemantics(
      excluding: !widget.present,
      child: SizeTransition(
        sizeFactor: _controller.drive(CurveTween(curve: Curves.easeOutCubic)),
        alignment: Alignment.topCenter,
        child: FadeTransition(opacity: _controller, child: widget.child),
      ),
    ),
  );
}
