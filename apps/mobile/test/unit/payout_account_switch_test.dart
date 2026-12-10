import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/data/host_wallet_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_method_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_controller.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_screen.dart';
import 'package:dilki_mobile/features/payouts/reauth/data/step_up_repository.dart';
import 'package:dilki_mobile/features/payouts/reauth/step_up_sheet.dart';
import 'package:dilki_mobile/features/payouts/setup/payout_setup_controller.dart';
import 'package:dilki_mobile/features/payouts/setup/payout_setup_screen.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_earnings_controller.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_controller.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_screen.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

const _a = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _b = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

class _Account extends Notifier<String?> {
  @override
  String? build() => _a;
  void use(String account) => state = account;
}

final _accountProvider = NotifierProvider<_Account, String?>(_Account.new);

class _History extends WithdrawalHistoryController {
  @override
  WdHistoryState build() => const WdHistoryLoaded(items: [], nextCursor: null);
}

class _Methods implements PayoutMethodConfirmationRepository {
  _Methods(this.account);
  final String account;
  final prepared = <BankDraft>[];
  final confirmed = <(String, String, String)>[];

  @override
  Future<PayoutMethodInfo> current() async =>
      const PayoutMethodInfo(method: null, cooldown: null, supportedTypes: {PayoutMethodType.bank});

  @override
  Future<PayoutMethodSummary> save(PayoutMethodDraft draft) async => throw StateError('OTP confirmation is required');

  @override
  Future<String> prepare(PayoutMethodDraft draft, {required String requestKey, required int expectedVersion}) async {
    prepared.add(draft as BankDraft);
    return 'intent-$account';
  }

  @override
  Future<PayoutMethodSummary> confirm({
    required String intentId,
    required String requestKey,
    required String stepUpToken,
  }) async {
    confirmed.add((intentId, requestKey, stepUpToken));
    return const PayoutMethodSummary(type: PayoutMethodType.bank, last4: '4321', version: 1);
  }

  @override
  Future<PayoutMethodSummary?> recover(String requestKey) async => null;
}

class _Proof implements AccountBoundStepUpApi {
  _Proof(this.accountId);
  @override
  final String accountId;
  final checked = Completer<String>();
  final _retired = StreamController<void>.broadcast();
  @override
  bool get isActive => true;
  @override
  Stream<void> get retired => _retired.stream;
  @override
  Future<StepUpChallenge> send() async => const StepUpChallenge(
    id: 'test-challenge',
    maskedDestination: '+91 ••••••0000',
    codeLength: 6,
    resendAfter: Duration(seconds: 42),
  );
  @override
  Future<String> verify(String challengeId, String code) => checked.future;
  void dispose() => unawaited(_retired.close());
}

class _Wallet extends HostWalletController {
  @override
  HostWalletState build() => const HostWalletLoaded(
    HostWallet(
      available: 0,
      lifetimeEarned: 10000,
      pending: 10000,
      commissionPercent: 0,
      minWithdrawal: 10000,
      fiatEstimate: Money(amountMinor: 0, currency: 'INR'),
      kycStatus: WalletKycStatus.pending,
      payoutMethod: null,
      earningsCurrency: 'INR',
      withdrawalsEnabled: false,
    ),
  );
}

class _Earnings extends HostEarningsController {
  @override
  HostEarningsState build() => const HostEarningsState(loading: false);
}

class _Shell extends ShellController {
  @override
  ShellState build() => const ShellLoaded(
    ShellSummary(
      nickname: 'Synthetic host',
      publicId: 'TEST-HOST',
      avatarUrl: null,
      diamondBalance: 0,
      availableEarnings: 0,
      isApprovedHost: true,
      unreadChats: 0,
    ),
  );
}

class _Fixture {
  const _Fixture(this.container, this.first, this.second, this.firstProof, this.secondProof);
  final ProviderContainer container;
  final _Methods first, second;
  final _Proof firstProof, secondProof;
}

Future<_Fixture> _pump(WidgetTester t, {bool wallet = false}) async {
  t.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  EditableText.debugDeterministicCursor = true;
  addTearDown(() => EditableText.debugDeterministicCursor = false);
  await loadAppFonts();
  final first = _Methods(_a), second = _Methods(_b), firstProof = _Proof(_a), secondProof = _Proof(_b);
  final attempts = <String?, String?>{};
  final container = ProviderContainer(
    overrides: [
      chatAccountProvider.overrideWith((ref) => ref.watch(_accountProvider)),
      payoutMethodRepositoryProvider.overrideWith((ref) => ref.watch(chatAccountProvider) == _a ? first : second),
      payoutMethodAttemptPersistenceProvider.overrideWith((ref) {
        final account = ref.watch(chatAccountProvider);
        return PayoutMethodAttemptPersistence(
          read: () async => attempts[account],
          write: (value) async => attempts[account] = value,
        );
      }),
      intentStepUpApiProvider.overrideWith((ref, action) {
        final account = ref.watch(chatAccountProvider);
        expect(action.purpose, StepUpPurpose.payoutMethodChange);
        expect(action.intentId, 'intent-$account');
        return account == _a ? firstProof : secondProof;
      }),
      onlineProvider.overrideWith((ref) => Stream.value(!wallet)),
      hostWalletControllerProvider.overrideWith(_Wallet.new),
      hostEarningsControllerProvider.overrideWith(_Earnings.new),
      withdrawalHistoryControllerProvider.overrideWith(_History.new),
      shellControllerProvider.overrideWith(_Shell.new),
    ],
  );
  addTearDown(container.dispose);
  addTearDown(firstProof.dispose);
  addTearDown(secondProof.dispose);
  final router = GoRouter(
    initialLocation: wallet ? '/screen/32' : '/screen/33',
    routes: [
      GoRoute(
        path: '/screen/:id',
        builder: (_, state) => switch (state.pathParameters['id']) {
          '33' => const PayoutSetupScreen(),
          '32' => const HostWalletScreen(),
          '35' => const WithdrawalHistoryScreen(params: {}),
          final id => Scaffold(body: Text('screen $id')),
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
      ),
    ),
  );
  await t.pumpAndSettle();
  return _Fixture(container, first, second, firstProof, secondProof);
}

Finder _field(String label) => find.descendant(of: find.bySemanticsLabel(label), matching: find.byType(TextField));
const _labels = ['Account holder name', 'Account number', 'IFSC code', 'PAN'];

Future<void> _openBank(WidgetTester t) async {
  await t.tap(find.text('Bank transfer'));
  await t.pump();
  await t.ensureVisible(find.text('Continue'));
  await t.tap(find.text('Continue'));
  await t.pumpAndSettle();
}

Future<void> _fill(WidgetTester t, {required bool first}) async {
  final values = first
      ? ['Synthetic Alpha', '123456789012', 'TEST0123456', 'ABCDE1234F']
      : ['Synthetic Beta', '987654321098', 'TEST0654321', 'FGHIJ5678K'];
  for (var i = 0; i < _labels.length; i++) {
    await t.ensureVisible(_field(_labels[i]));
    await t.enterText(_field(_labels[i]), values[i]);
  }
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
}

Future<void> _submit(WidgetTester t) async {
  await t.ensureVisible(find.text('Submit'));
  await t.tap(find.text('Submit'));
  // The page keeps its frozen confirmation spinner behind the sheet.
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('a mounted bank form clears sensitive drafts and touched errors when the account changes', (t) async {
    final fixture = await _pump(t);
    await _openBank(t);
    await _fill(t, first: true);
    fixture.container.read(_accountProvider.notifier).use(_b);
    await t.pumpAndSettle();
    await _openBank(t);
    for (final label in _labels) {
      expect(t.widget<TextField>(_field(label)).controller!.text, isEmpty, reason: label);
    }
    await t.enterText(_field('PAN'), 'A');
    await t.pump();
    expect(find.textContaining('Enter a valid 10-character PAN'), findsNothing);
    await _fill(t, first: false);
    await _submit(t);
    expect(fixture.first.prepared, isEmpty);
    final draft = fixture.second.prepared.single;
    expect((draft.holderName, draft.accountNumber, draft.pan), ('Synthetic Beta', '987654321098', 'FGHIJ5678K'));
    await t.tap(find.bySemanticsLabel('Close'));
    await t.pumpAndSettle();
    expect(fixture.second.confirmed, isEmpty);
  });

  testWidgets('switching accounts during OTP releases the new form and ignores the old verified token', (t) async {
    final fixture = await _pump(t);
    await _openBank(t);
    await _fill(t, first: true);
    await _submit(t);
    expect(find.byType(StepUpSheet), findsOneWidget);
    await t.enterText(find.bySemanticsLabel('Verification code'), '123456');
    await t.pump();
    await t.tap(find.text('Confirm'));
    await t.pump();
    fixture.container.read(_accountProvider.notifier).use(_b);
    await t.pump();
    await t.pumpAndSettle();
    expect(find.byType(StepUpSheet), findsNothing);
    await _openBank(t);
    for (final label in _labels) {
      expect(t.widget<TextField>(_field(label)).controller!.text, isEmpty, reason: label);
    }
    await _fill(t, first: false);
    await _submit(t);
    expect(find.byType(StepUpSheet), findsOneWidget, reason: 'the old proof flag cannot lock account B');
    fixture.firstProof.checked.complete('late-token-for-A');
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byType(StepUpSheet), findsOneWidget);
    expect(fixture.first.confirmed, isEmpty);
    expect(fixture.second.confirmed, isEmpty);
    fixture.secondProof.checked.complete('token-for-B');
    await t.enterText(find.bySemanticsLabel('Verification code'), '654321');
    await t.pump();
    await t.tap(find.text('Confirm'));
    await t.pumpAndSettle();
    expect(find.text('screen 51'), findsOneWidget);
    expect(fixture.second.confirmed.single.$1, 'intent-$_b');
    expect(fixture.second.confirmed.single.$3, 'token-for-B');
    expect(fixture.second.prepared.single.pan, 'FGHIJ5678K');
    expect(t.takeException(), isNull);
  });

  testWidgets('INR wallet exposes withdrawal recovery while offline, below minimum and KYC-blocked', (t) async {
    await _pump(t, wallet: true);
    final cashOut = t.widget<DilkiButton>(find.widgetWithText(DilkiButton, 'View KYC status'));
    expect(cashOut.onPressed, isNull);
    await t.ensureVisible(find.text('Withdrawal history'));
    await t.pumpAndSettle();
    await t.tap(find.text('Withdrawal history'));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('View withdrawal'));
    await t.pumpAndSettle();
    expect(find.text('screen 34'), findsOneWidget);
  });
}
