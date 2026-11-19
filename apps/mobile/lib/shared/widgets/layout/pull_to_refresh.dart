import 'dart:async';

import 'package:flutter/widgets.dart';

/// The scroll handling of the lists that refresh on a pull (13, 25, 27, 31, 35): [onRefresh]
/// once per pull past [threshold] px above the top, [onNearEnd] when the end is less than
/// [nearEnd] px away. A drag past the threshold sends many scroll updates; calling the refresh
/// on each of them sent one request per frame (about 17 for one pull).
class PullToRefreshListener extends StatefulWidget {
  const PullToRefreshListener({
    super.key,
    required this.onRefresh,
    required this.child,
    this.onNearEnd,
    this.threshold = 64,
    this.nearEnd = 400,
  });

  final Future<void> Function() onRefresh;
  final VoidCallback? onNearEnd;
  final double threshold;
  final double nearEnd;
  final Widget child;

  @override
  State<PullToRefreshListener> createState() => _PullToRefreshListenerState();
}

class _PullToRefreshListenerState extends State<PullToRefreshListener> {
  /// The current pull already refreshed; the next pull may once this one is over.
  bool _fired = false;

  bool _onNotification(ScrollNotification n) {
    if (n.depth != 0) return false;
    final m = n.metrics;
    if (n is ScrollUpdateNotification && n.dragDetails != null && m.pixels < -widget.threshold && !_fired) {
      _fired = true;
      unawaited(widget.onRefresh());
    }
    // Back at the top (the bounce ended) or the scroll stopped: the pull is over.
    if (n is ScrollEndNotification || (n is ScrollUpdateNotification && m.pixels >= 0)) _fired = false;
    final nearEnd = widget.onNearEnd;
    if (nearEnd != null && m.maxScrollExtent - m.pixels < widget.nearEnd) nearEnd();
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(onNotification: _onNotification, child: widget.child);
}
