import 'dart:async';
import 'dart:io';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/data/host_earnings_repository.dart';
import 'package:dilki_mobile/features/payouts/data/host_wallet_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_earnings_controller.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_earnings_view.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_screen.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/language_pill.dart';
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
HostWallet _wallet({
  WalletKycStatus kyc = WalletKycStatus.actionNeeded,
  bool enabled = false,
  int available = 29122,
  bool method = false,
  DateTime? next,
  List<String> blocked = const [],
}) => HostWallet(
  available: available,
  lifetimeEarned: 29122,
  pending: 0,
  commissionPercent: 0,
  minWithdrawal: 10000,
  fiatEstimate: null,
  kycStatus: kyc,
  earningsCurrency: 'INR',
  withdrawalsEnabled: enabled,
  nextWithdrawalAt: next,
  blockedReasons: blocked,
  payoutMethod: method
      ? const PayoutMethodSummary(
          type: PayoutMethodType.bank,
          last4: '•••• 1234',
          state: 'READY',
          verification: 'MANUAL_TEST',
        )
      : null,
);
HostEarningsView _view({
  HostEarningsState? state,
  ValueChanged<EarningsPeriod>? onPeriod,
  HostWallet? wallet,
  bool online = true,
  VoidCallback? onKyc,
  VoidCallback? onWithdraw,
  VoidCallback? onLanguage,
}) => HostEarningsView(
  state: state ?? HostEarningsState(report: _report(), loading: false),
  wallet:
      wallet ??
      const HostWallet(
        available: 29122,
        lifetimeEarned: 9999,
        pending: 0,
        commissionPercent: 0,
        minWithdrawal: 10000,
        fiatEstimate: null,
        kycStatus: WalletKycStatus.actionNeeded,
        payoutMethod: null,
        earningsCurrency: 'INR',
      ),
  onKyc: onKyc ?? _noop,
  onMethod: _noop,
  onWithdraw: onWithdraw ?? _noop,
  onHistory: _noop,
  onLanguage: onLanguage ?? _noop,
  name: 'Host',
  avatar: MemoryImage(File('test/fixtures/host-earnings/host.webp').readAsBytesSync()),
  imageForEntry: (entry) => MemoryImage(
    File('test/fixtures/host-earnings/${entry.id == 'voice' ? 'poorvi' : 'aarav'}.webp').readAsBytesSync(),
  ),
  deviceOnline: online,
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
  testWidgets('approved Earnings design shows separate cards and reuses the language pill without a test banner', (
    t,
  ) async {
    var languages = 0;
    await pumpFrame(
      t,
      Scaffold(
        body: _view(
          wallet: _wallet(),
          state: HostEarningsState(report: _report(empty: true), loading: false),
          onLanguage: () => languages++,
        ),
      ),
      size: const Size(448, 997),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('earnings-available-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('earnings-setup-card')), findsOneWidget);
    expect(find.text('Available to withdraw'), findsOneWidget);
    expect(find.text('₹291.22'), findsNWidgets(2));
    expect(find.text('Earnings today'), findsOneWidget);
    expect(find.text('Identity verification'), findsOneWidget);
    expect(find.text('Payout account'), findsOneWidget);
    expect(find.textContaining('TEST MODE'), findsNothing);
    expect(find.text('View withdrawal'), findsNothing);
    expect(find.byType(LanguagePill), findsOneWidget);
    await t.tap(find.byType(LanguagePill));
    expect(languages, 1);
    final path = Platform.environment['HOST_EARNINGS_DESIGN_PREVIEW'];
    if (path != null) {
      final frame = await captureFrame(t);
      await t.runAsync(() async => File(path).writeAsBytes(image.encodePng(frame)));
    }
    await t.ensureVisible(find.text('Withdrawal history'));
    expect(find.text('No earnings today'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('KYC action changes to Withdraw only after approval and retains all withdrawal eligibility gates', (
    t,
  ) async {
    var kycs = 0, withdrawals = 0;
    Future<void> pump(HostWallet wallet, {bool online = true}) async {
      await pumpFrame(
        t,
        Scaffold(
          body: _view(wallet: wallet, online: online, onKyc: () => kycs++, onWithdraw: () => withdrawals++),
        ),
      );
      await t.pumpAndSettle();
    }

    DilkiButton primary() => t.widget<DilkiButton>(find.byKey(const ValueKey('earnings-primary-action')));
    await pump(_wallet());
    expect(primary().label, 'Complete KYC');
    await t.tap(find.byKey(const ValueKey('earnings-primary-action')));
    expect(kycs, 1);
    await pump(_wallet(kyc: WalletKycStatus.pending));
    expect(primary().label, 'View KYC status');
    expect(withdrawals, 0);
    for (final wallet in [
      _wallet(kyc: WalletKycStatus.verified, method: true),
      _wallet(kyc: WalletKycStatus.verified, method: true, enabled: true, available: 9999),
      _wallet(kyc: WalletKycStatus.verified, enabled: true),
      _wallet(
        kyc: WalletKycStatus.verified,
        method: true,
        enabled: true,
        next: DateTime.utc(2030),
        blocked: ['WITHDRAWAL_COOLDOWN'],
      ),
    ]) {
      await pump(wallet);
      expect(primary().label, 'Withdraw');
      expect(primary().onPressed, isNull);
    }
    await pump(_wallet(kyc: WalletKycStatus.verified, method: true, enabled: true), online: false);
    expect(primary().onPressed, isNull);
    await pump(_wallet(kyc: WalletKycStatus.verified, method: true, enabled: true));
    await t.tap(find.byKey(const ValueKey('earnings-primary-action')));
    expect(withdrawals, 1);
    expect(kycs, 1);
  });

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
    final legacyReadOnlyWallet = HostWallet.fromJson(
      Json({
        'earnings_currency': 'INR',
        'available_paise': 422,
        'lifetime_earned_paise': 9999,
        'withdrawals_enabled': false,
      }),
    );
    expect(legacyReadOnlyWallet.kycStatus, WalletKycStatus.actionNeeded);
    expect(legacyReadOnlyWallet.withdrawalsEnabled, isFalse);
    wallet.gate.complete(legacyReadOnlyWallet);
    await t.pump();
    await t.pump();
    expect(find.byType(DilkiBottomNav), findsOneWidget);
    report.requests.single.$3.complete(_report());
    await t.pumpAndSettle();
    expect(find.text('₹4.22'), findsNWidgets(2));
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
      await t.ensureVisible(find.byKey(const ValueKey('earnings-filter')));
      await t.tap(find.byKey(const ValueKey('earnings-filter')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
