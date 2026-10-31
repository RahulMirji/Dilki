@Tags(['parity'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/host_ops/dashboard/before_online_sheet.dart';
import 'package:frndu_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:frndu_mobile/features/host_ops/dashboard/dashboard_view.dart';
import 'package:frndu_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:frndu_mobile/features/host_ops/history/history_controller.dart';
import 'package:frndu_mobile/features/host_ops/history/history_sheets.dart';
import 'package:frndu_mobile/features/host_ops/history/history_view.dart';
import 'package:frndu_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:frndu_mobile/features/onboarding/permissions/permissions_view.dart';
import 'package:frndu_mobile/features/shell/app_shell_view.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';

import '../support/frame_harness.dart';

// 24 Host Dashboard (11 frames) and 25 Host Call History (10 frames). The host bar belongs to the
// shell (00) and is compared too.

final _priya = MemoryImage(File('test/fixtures/photos/priya.jpg').readAsBytesSync());
final _rohan = MemoryImage(File('test/fixtures/photos/rohan.jpg').readAsBytesSync());

const _requirements = HostRequirements(languages: ['Hindi', 'English', 'Kannada'], termsAccepted: true);

HostAvailability _availability({
  bool online = false,
  bool onCall = false,
  bool voice = true,
  bool video = true,
  bool chat = false,
  HostRequirements requirements = _requirements,
}) => HostAvailability(
  online: online,
  onCall: onCall,
  voice: voice,
  video: video,
  chat: chat,
  requirements: requirements,
  autoOffline: null,
);

const _stats = HostStats(diamonds: 480, callsCompleted: 12, talkSeconds: 4800, missedCalls: 1);

DashboardLoaded _loaded(HostAvailability a, {AutoOfflineNotice? notice}) =>
    DashboardLoaded(availability: a, stats: _stats, granted: AppPermission.values.toSet(), notice: notice);

void _noop() {}

Widget _view(DashboardState s, {bool deviceOnline = true, ScrollController? scroll}) => Scaffold(
  resizeToAvoidBottomInset: false,
  body: AppShellView(
    tab: ShellTab.hostDashboard,
    unreadChats: 0,
    onTab: (_) {},
    child: DashboardView(
      state: s,
      name: 'Priya',
      avatar: _priya,
      initial: 'P',
      deviceOnline: deviceOnline,
      onAvatar: _noop,
      onMaster: (_) {},
      onChannel: (_, _) {},
      onRetry: _noop,
      onHistory: _noop,
      onEarnings: _noop,
      onProfile: _noop,
      scrollController: scroll,
    ),
  ),
);

Future<void> _frame(
  WidgetTester t,
  String frame,
  DashboardState s, {
  bool deviceOnline = true,
  double scroll = 0,
}) async {
  final controller = ScrollController(initialScrollOffset: scroll);
  addTearDown(controller.dispose);
  await pumpFrame(t, _view(s, deviceOnline: deviceOnline, scroll: controller));
  await expectParity(t, frame);
}

Future<void> _over(WidgetTester t, String frame, Widget overlay) async {
  await pumpFrame(
    t,
    Stack(
      fit: StackFit.expand,
      children: [
        _view(_loaded(_availability())),
        ColoredBox(color: AppColors.scrim),
        overlay,
      ],
    ),
  );
  await expectParity(t, frame);
}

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
  group('24 Host Dashboard', () {
    testWidgets(
      'Offline-Master-Off',
      (t) => _frame(t, '24_Host-Dashboard_Offline-Master-Off', _loaded(_availability())),
    );
    testWidgets(
      'Online-Master-On',
      (t) => _frame(t, '24_Host-Dashboard_Online-Master-On', _loaded(_availability(online: true))),
    );
    testWidgets(
      'Online-Scrolled',
      (t) => _frame(t, '24_Host-Dashboard_Online-Scrolled', _loaded(_availability(online: true)), scroll: 230),
    );
    testWidgets(
      'On-A-Call',
      (t) => _frame(t, '24_Host-Dashboard_On-A-Call', _loaded(_availability(online: true, onCall: true))),
    );
    testWidgets(
      'Voice-Video-Off',
      (t) => _frame(t, '24_Host-Dashboard_Voice-Video-Off', _loaded(_availability(voice: false, video: false))),
    );
    testWidgets(
      'Before-Online-Sheet',
      (t) => _over(
        t,
        '24_Host-Dashboard_Before-Online-Sheet',
        Align(
          alignment: Alignment.bottomCenter,
          child: BeforeOnlineSheet(
            rows: const [
              BeforeOnlineRow(item: BeforeOnlineItem.permissions, done: false),
              BeforeOnlineRow(item: BeforeOnlineItem.languages, done: true, detail: 'Hindi, English, Kannada'),
              BeforeOnlineRow(item: BeforeOnlineItem.terms, done: false),
            ],
            onFix: (_) {},
          ),
        ),
      ),
    );
    testWidgets(
      'Before-Online-Permission-Dialog',
      (t) => _over(
        t,
        '24_Host-Dashboard_Before-Online-Permission-Dialog',
        PermissionOffDialog(permission: AppPermission.microphone, onOpenSettings: _noop, onNotNow: _noop),
      ),
    );
    testWidgets(
      'Auto-Offline-Notice',
      (t) => _frame(
        t,
        '24_Host-Dashboard_Auto-Offline-Notice',
        _loaded(_availability(), notice: const AutoOfflineNotice(missedCalls: 3)),
      ),
    );
    testWidgets('Loading', (t) => _frame(t, '24_Host-Dashboard_Loading', const DashboardLoading()));
    testWidgets('Error', (t) => _frame(t, '24_Host-Dashboard_Error', const DashboardFailed()));
    testWidgets(
      'Connection-Offline',
      (t) => _frame(t, '24_Host-Dashboard_Connection-Offline', _loaded(_availability()), deviceOnline: false),
    );
  });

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
