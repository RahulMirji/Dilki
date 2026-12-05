@Tags(['parity'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:dilki_mobile/features/host_ops/history/history_controller.dart';
import 'package:dilki_mobile/features/host_ops/history/history_sheets.dart';
import 'package:dilki_mobile/features/host_ops/history/history_view.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

// 25 Host Call History (10 frames). The unchanged host bar belongs to shell (00).
// Screen 24 follows the approved image reference; see host_dashboard_layout_test.dart.

final _rohan = MemoryImage(File('test/fixtures/photos/rohan.jpg').readAsBytesSync());

void _noop() {}

// ------------------------------------------------------------------ 25

/// The day the frames call Today.
final _now = DateTime(2026, 10, 9, 12);

HostCallsPage _page() =>
    HostCallsPage.fromJson(Json.of(jsonDecode(File('test/fixtures/host_ops/calls_page.json').readAsStringSync())));

HistoryState _history({HostCallStatus? status, HistoryBody? body, bool cached = false, bool loadingMore = false}) {
  final page = _page();
  final items = status == null
      ? page.items
      : [
          for (final c in page.items)
            if (c.status == status) c,
        ];
  return HistoryState(
    filters: HostCallsQuery(status: status),
    body: body ?? HistoryLoaded(items: items, nextCursor: page.nextCursor, cached: cached, loadingMore: loadingMore),
  );
}

Widget _historyView(HistoryState s, {ScrollController? scroll}) => Scaffold(
  resizeToAvoidBottomInset: false,
  body: AppShellView(
    tab: ShellTab.hostDashboard,
    unreadChats: 0,
    onTab: (_) {},
    child: HistoryView(
      state: s,
      now: _now,
      image: (url) => url == null ? null : _rohan,
      onStatus: (_) {},
      onDates: _noop,
      onCall: (_) {},
      onRetry: _noop,
      onRetryPage: _noop,
      onResetFilters: _noop,
      onDashboard: _noop,
      onRefresh: () async {},
      onNearEnd: _noop,
      scrollController: scroll,
    ),
  ),
);

Future<void> _history25(WidgetTester t, String frame, HistoryState s, {double scroll = 0}) async {
  final controller = ScrollController(initialScrollOffset: scroll);
  addTearDown(controller.dispose);
  await pumpFrame(t, _historyView(s, scroll: controller));
  await expectParity(t, frame);
}

Future<void> _sheet25(WidgetTester t, String frame, Widget sheet) async {
  await pumpFrame(
    t,
    Stack(
      fit: StackFit.expand,
      children: [
        _historyView(_history()),
        ColoredBox(color: AppColors.scrim),
        Align(alignment: Alignment.bottomCenter, child: sheet),
      ],
    ),
  );
  await expectParity(t, frame);
}

void main() {
  group('25 Host Call History', () {
    testWidgets('Default', (t) => _history25(t, '25_Host-Call-History_Default', _history()));
    testWidgets(
      'Filter-Missed',
      (t) => _history25(t, '25_Host-Call-History_Filter-Missed', _history(status: HostCallStatus.missed)),
    );
    testWidgets(
      'Loading-More',
      (t) => _history25(t, '25_Host-Call-History_Loading-More', _history(loadingMore: true), scroll: 360),
    );
    testWidgets(
      'Date-Range-Sheet',
      (t) => _sheet25(
        t,
        '25_Host-Call-History_Date-Range-Sheet',
        DateRangeSheet(now: _now, from: DateTime(2026, 10, 2), to: DateTime(2026, 10, 9)),
      ),
    );
    testWidgets(
      'Call-Detail-Sheet',
      (t) => _sheet25(
        t,
        '25_Host-Call-History_Call-Detail-Sheet',
        CallDetailSheet(call: _page().items.first, image: null),
      ),
    );
    testWidgets(
      'Loading',
      (t) => _history25(t, '25_Host-Call-History_Loading', _history(body: const HistoryLoading())),
    );
    testWidgets(
      'Empty',
      (t) =>
          _history25(t, '25_Host-Call-History_Empty', _history(body: const HistoryLoaded(items: [], nextCursor: null))),
    );
    testWidgets(
      'Empty-Filtered',
      (t) => _history25(
        t,
        '25_Host-Call-History_Empty-Filtered',
        _history(
          status: HostCallStatus.rejected,
          body: const HistoryLoaded(items: [], nextCursor: null),
        ),
      ),
    );
    testWidgets('Error', (t) => _history25(t, '25_Host-Call-History_Error', _history(body: const HistoryFailed())));
    testWidgets('Offline-Cached', (t) => _history25(t, '25_Host-Call-History_Offline-Cached', _history(cached: true)));
  });
}
