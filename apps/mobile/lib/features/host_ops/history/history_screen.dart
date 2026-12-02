import 'dart:async';

import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:dilki_mobile/features/host_ops/history/history_controller.dart';
import 'package:dilki_mobile/features/host_ops/history/history_sheets.dart';
import 'package:dilki_mobile/features/host_ops/history/history_view.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 25 Host Call History, opened from the dashboard's Call history link. It keeps the host bar
/// with Dashboard active (the bar has no Calls tab; Leaderboard took its place).
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> with WidgetsBindingObserver {
  final _scroll = ScrollController();

  HistoryController get _ctrl => ref.read(historyControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_ctrl.refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.dispose();
    super.dispose();
  }

  static ImageProvider? _image(String? url) => url == null ? null : NetworkImage(url);

  Future<void> _dates() async {
    final filters = ref.read(historyControllerProvider).filters;
    final range = await showDilkiSheet<HistoryDateRange>(
      context,
      builder: (_) =>
          DateRangeSheet(now: hostReportingTime(ref.read(clockProvider)()), from: filters.from, to: filters.to),
    );
    if (range == null || !mounted) return;
    await _ctrl.setDates(from: range.from, to: range.to);
  }

  Future<void> _detail(HostCall call) => showDilkiSheet<void>(
    context,
    builder: (_) => CallDetailSheet(call: call, image: _image(call.callerPhotoUrl)),
  );

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(historyControllerProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AppShell(
        tab: ShellTab.hostDashboard,
        isTabRoot: false,
        child: HistoryView(
          state: s,
          now: ref.read(clockProvider)(),
          image: _image,
          scrollController: _scroll,
          onStatus: (status) => unawaited(_ctrl.setStatus(status)),
          onDates: () => unawaited(_dates()),
          onCall: (call) => unawaited(_detail(call)),
          onRetry: () => unawaited(_ctrl.load()),
          onRetryPage: () => unawaited(_ctrl.loadMore()),
          onResetFilters: () => unawaited(_ctrl.resetFilters()),
          onDashboard: () => context.goScreen('24'),
          onRefresh: _ctrl.refresh,
          onNearEnd: () => unawaited(_ctrl.loadMore()),
        ),
      ),
    );
  }
}
