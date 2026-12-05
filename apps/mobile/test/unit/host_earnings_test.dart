import 'dart:async';
import 'dart:io';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/data/host_earnings_repository.dart';
import 'package:dilki_mobile/features/payouts/data/host_wallet_repository.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_earnings_controller.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_earnings_view.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_screen.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/navigation/page_back_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import '../support/frame_harness.dart';

Map<String, Object?> _json({EarningsPeriod period = EarningsPeriod.today, String? cursor, bool empty = false}) => {
  'range': period.value,
  'reporting_timezone': 'Asia/Kolkata',
  'currency': 'INR',
  'from': '2026-12-03T18:30:00Z',
  'to': '2026-12-04T18:30:00Z',
  'as_of': '2026-12-04T14:00:00Z',
  'summary': {
    'total_paise': empty ? 0 : 422,
    'voice_paise': empty ? 0 : 240,
    'video_paise': empty ? 0 : 180,
    'message_paise': empty ? 0 : 2,
    'adjustment_paise': 0,
    'call_count': empty ? 0 : 2,
    'message_count': empty ? 0 : 1,
    'voice_seconds': empty ? 0 : 120,
    'video_seconds': empty ? 0 : 30,
  },
  'items': empty
      ? []
      : [
          {
            'id': 'mixed',
            'kind': 'MIXED',
            'counterpart_name': 'Aarav',
            'amount_paise': 300,
            'credited_at': '2026-12-04T10:00:00Z',
            'duration_seconds': 90,
            'voice_seconds': 60,
            'video_seconds': 30,
          },
          {
            'id': 'voice',
            'kind': 'VOICE',
            'counterpart_name': 'Poorvi M',
            'amount_paise': 120,
            'credited_at': '2026-12-04T09:00:00Z',
            'duration_seconds': 60,
            'voice_seconds': 60,
            'video_seconds': 0,
          },
          {
            'id': 'message',
            'kind': 'MESSAGE',
            'counterpart_name': 'Aarav',
            'amount_paise': 2,
            'credited_at': '2026-12-04T08:00:00Z',
            'duration_seconds': 0,
            'voice_seconds': 0,
            'video_seconds': 0,
          },
        ],
  'next_cursor': cursor,
};
HostEarningsReport _report({EarningsPeriod period = EarningsPeriod.today, String? cursor, bool empty = false}) =>
    HostEarningsReport.fromJson(Json(_json(period: period, cursor: cursor, empty: empty)));
void _noop() {}
HostEarningsView _view({HostEarningsState? state, ValueChanged<EarningsPeriod>? onPeriod}) => HostEarningsView(
  state: state ?? HostEarningsState(report: _report(), loading: false),
  lifetimePaise: 9999,
  name: 'Host',
  avatar: MemoryImage(File('test/fixtures/host-earnings/host.webp').readAsBytesSync()),
  imageForEntry: (entry) => MemoryImage(
    File('test/fixtures/host-earnings/${entry.id == 'voice' ? 'poorvi' : 'aarav'}.webp').readAsBytesSync(),
  ),
  deviceOnline: true,
  onBack: _noop,
  onPeriod: onPeriod ?? (_) {},
  onRefresh: () async {},
  onMore: _noop,
);

class _Repo implements HostEarningsRepository {
  final requests = <(EarningsPeriod, String?, Completer<HostEarningsReport>)>[];
  @override
  Future<HostEarningsReport> list(EarningsPeriod period, {String? cursor}) {
    final answer = Completer<HostEarningsReport>();
    requests.add((period, cursor, answer));
    return answer.future;
  }
}

class _Account extends Notifier<String> {
  @override
  String build() => 'first-host';
  void change(String id) => state = id;
}

final _account = NotifierProvider<_Account, String>(_Account.new);

ProviderContainer _container(_Repo repo) {
  final container = ProviderContainer(
    overrides: [
      hostEarningsRepositoryProvider.overrideWithValue(repo),
      chatAccountProvider.overrideWith((ref) => ref.watch(_account)),
      chatEventsProvider.overrideWithValue(const NoChatEvents()),
      onlineProvider.overrideWith((ref) => const Stream.empty()),
    ],
  );
  addTearDown(container.dispose);
  container.listen(hostEarningsControllerProvider, (_, _) {});
  return container;
}

class _Wallet implements HostWalletRepository {
  final gate = Completer<HostWallet>();
  @override
  Future<HostWallet> wallet() => gate.future;
}

class _Shell implements ShellRepository {
  @override
  Future<ShellSummary> summary() async => const ShellSummary(
    nickname: 'Host',
    publicId: '123',
    avatarUrl: null,
    diamondBalance: 0,
    availableEarnings: 422,
    isApprovedHost: true,
    unreadChats: 0,
  );
}

void main() {
  testWidgets('host Earnings retains its selected five-tab navigation while loading and after INR loads', (t) async {
    final wallet = _Wallet(), report = _Repo();
    await pumpFrame(
      t,
      const Scaffold(body: HostWalletScreen()),
      overrides: [
        hostWalletRepositoryProvider.overrideWithValue(wallet),
        hostEarningsRepositoryProvider.overrideWithValue(report),
        shellRepositoryProvider.overrideWithValue(_Shell()),
        chatAccountProvider.overrideWithValue('host'),
        chatEventsProvider.overrideWithValue(const NoChatEvents()),
        onlineProvider.overrideWith((ref) => Stream.value(true)),
      ],
    );
    expect(find.byType(DilkiBottomNav), findsOneWidget);
    expect(t.widget<DilkiBottomNav>(find.byType(DilkiBottomNav)).items, hasLength(5));
    expect(t.widget<DilkiBottomNav>(find.byType(DilkiBottomNav)).active, 3);
    wallet.gate.complete(
      HostWallet.fromJson(
        Json({
          'earnings_currency': 'INR',
          'available_paise': 422,
          'lifetime_earned_paise': 9999,
          'withdrawals_enabled': false,
        }),
      ),
    );
    await t.pump();
    await t.pump();
    expect(find.byType(DilkiBottomNav), findsOneWidget);
    report.requests.single.$3.complete(_report());
    await t.pumpAndSettle();
    expect(find.text('₹4.22'), findsOneWidget);
    expect(t.widget<DilkiBottomNav>(find.byType(DilkiBottomNav)).active, 3);
    expect(t.takeException(), isNull);
  });

  test('reports reject non-reconciling money and invalid paid duration', () {
    final bad = _json();
    (bad['summary']! as Map<String, Object?>)['total_paise'] = 423;
    expect(() => HostEarningsReport.fromJson(Json(bad)), throwsA(isA<ContractFailure>()));
    final entry = Map<String, Object?>.from((_json()['items']! as List).first as Map);
    entry['duration_seconds'] = 89;
    expect(() => HostEarning.fromJson(Json(entry)), throwsA(isA<ContractFailure>()));
  });
  test('switching filters drops the previous range response', () async {
    final repo = _Repo();
    final c = _container(repo);
    await pumpEventQueue();
    final controller = c.read(hostEarningsControllerProvider.notifier);
    final newer = controller.load(EarningsPeriod.month);
    repo.requests[1].$3.complete(_report(period: EarningsPeriod.month));
    await newer;
    repo.requests[0].$3.complete(_report());
    await pumpEventQueue();
    expect(c.read(hostEarningsControllerProvider).period, EarningsPeriod.month);
    expect(c.read(hostEarningsControllerProvider).report?.period, EarningsPeriod.month);
  });
  test('a refresh failure preserves loaded credits and can recover', () async {
    final repo = _Repo(), c = _container(repo);
    await pumpEventQueue();
    repo.requests[0].$3.complete(_report());
    await pumpEventQueue();
    final controller = c.read(hostEarningsControllerProvider.notifier), refresh = controller.load();
    repo.requests[1].$3.completeError(const NetworkFailure());
    await refresh;
    expect(c.read(hostEarningsControllerProvider).report?.items, hasLength(3));
    expect(c.read(hostEarningsControllerProvider).failure, isA<NetworkFailure>());
    final retry = controller.load();
    repo.requests[2].$3.complete(_report(empty: true));
    await retry;
    expect(c.read(hostEarningsControllerProvider).failure, isNull);
    expect(c.read(hostEarningsControllerProvider).report?.items, isEmpty);
  });
  test('changing accounts clears credits and rejects a late response from the previous host', () async {
    final repo = _Repo(), c = _container(repo);
    await pumpEventQueue();
    repo.requests[0].$3.complete(_report());
    await pumpEventQueue();
    c.read(_account.notifier).change('second-host');
    await pumpEventQueue();
    expect(c.read(hostEarningsControllerProvider).report, isNull);
    c.read(_account.notifier).change('third-host');
    await pumpEventQueue();
    repo.requests[2].$3.complete(_report(empty: true));
    await pumpEventQueue();
    repo.requests[1].$3.complete(_report());
    await pumpEventQueue();
    expect(c.read(hostEarningsControllerProvider).report?.items, isEmpty);
  });
  test('pagination from an old filter cannot replace the current filter', () async {
    final repo = _Repo(), c = _container(repo);
    await pumpEventQueue();
    repo.requests[0].$3.complete(_report(cursor: 'page-2'));
    await pumpEventQueue();
    final controller = c.read(hostEarningsControllerProvider.notifier), page = controller.loadMore();
    expect(repo.requests[1].$2, 'page-2');
    final range = controller.load(EarningsPeriod.year);
    repo.requests[2].$3.complete(_report(period: EarningsPeriod.year, empty: true));
    await range;
    repo.requests[1].$3.complete(_report());
    await page;
    expect(c.read(hostEarningsControllerProvider).period, EarningsPeriod.year);
    expect(c.read(hostEarningsControllerProvider).report?.items, isEmpty);
  });
  testWidgets('earnings show sender, credit date, amount, modes and paid duration under one header', (t) async {
    final originalShadows = debugDisableShadows;
    debugDisableShadows = false;
    final navigation = ValueNotifier(0);
    addTearDown(navigation.dispose);
    await pumpFrame(
      t,
      PageBackFrame(
        onBack: () => _noop,
        navigateBack: (_) {},
        navigation: navigation,
        child: Scaffold(body: _view()),
      ),
    );
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
    expect(find.text('Voice + video call'), findsOneWidget);
    expect(find.text('From Poorvi M'), findsOneWidget);
    expect(find.text('+₹3.00'), findsOneWidget);
    expect(find.text('4 Dec 2026, 3:30 PM'), findsOneWidget);
    expect(find.text('01:30'), findsOneWidget);
    expect(find.text('Paid call duration'), findsOneWidget);
    expect(find.text('Voice 01:00 · Video 00:30'), findsOneWidget);
    expect(find.text('Paid message'), findsOneWidget);
    expect(t.takeException(), isNull);
    final path = Platform.environment['HOST_EARNINGS_PREVIEW'];
    if (path != null) {
      final frame = await captureFrame(t);
      await t.runAsync(() async {
        await File(path).writeAsBytes(image.encodePng(frame));
      });
    }
    debugDisableShadows = originalShadows;
  });
  testWidgets('date picker offers all requested periods and selects a year', (t) async {
    EarningsPeriod? selected;
    await pumpFrame(t, Scaffold(body: _view(onPeriod: (period) => selected = period)));
    await t.tap(find.byKey(const ValueKey('earnings-filter')));
    await t.pumpAndSettle();
    for (final label in ['Today', 'Yesterday', 'Last 7 days', 'Last 30 days', 'Last 90 days', 'Last year']) {
      expect(find.text(label), findsWidgets);
    }
    await t.tap(find.text('Last year'));
    await t.pumpAndSettle();
    expect(selected, EarningsPeriod.year);
    expect(t.takeException(), isNull);
  });
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('small ${locale.languageCode} earnings and date picker fit enlarged text', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpFrame(
        t,
        Scaffold(body: _view()),
        locale: locale,
        size: const Size(320, 568),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.tap(find.byKey(const ValueKey('earnings-filter')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
