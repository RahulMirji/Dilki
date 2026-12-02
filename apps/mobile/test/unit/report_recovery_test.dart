import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/features/safety/report/data/report_attempt_store.dart';
import 'package:dilki_mobile/features/safety/report/data/report_repository.dart';
import 'package:dilki_mobile/features/safety/report/report_controller.dart';
import 'package:dilki_mobile/features/safety/report/report_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

const subject = ReportSubject(ReportContextKind.call, 'call-42');
const target = ReportTarget(id: 'peer-7', name: 'Caller');

class _Reports implements ReportRepository {
  bool loseResponse = false;
  final cases = <String, String>{};
  final keys = <String>[];

  @override
  Future<ReportTarget> target(ReportSubject subject) async => const ReportTarget(id: 'peer-7', name: 'Caller');

  @override
  Future<String> submit(ReportDraft draft, {required String idempotencyKey}) async {
    keys.add(idempotencyKey);
    final result = cases.putIfAbsent(idempotencyKey, () => 'R-${cases.length + 1}');
    if (loseResponse) {
      loseResponse = false;
      throw const NetworkFailure(timedOut: true);
    }
    return result;
  }
}

class _FailingStore extends ReportAttemptStore {
  _FailingStore() : super(SecureStore(), () async => 'account-a');
  @override
  Future<void> save(ReportSubject subject, ReportAttempt attempt) async => throw const StorageFailure('test outage');
}

ReportAttemptStore store(String account) => ReportAttemptStore(SecureStore(), () async => account);

Future<ProviderContainer> _loaded(_Reports reports, ReportAttemptStore attempts) async {
  final container = ProviderContainer(
    overrides: [
      reportRepositoryProvider.overrideWithValue(reports),
      reportAttemptStoreProvider.overrideWithValue(attempts),
      onlineProvider.overrideWith((ref) => Stream.value(true)),
    ],
  );
  addTearDown(container.dispose);
  final ready = Completer<void>();
  container.listen(reportControllerProvider(subject), (_, state) {
    if (state.target is TargetLoaded && !ready.isCompleted) ready.complete();
  }, fireImmediately: true);
  await ready.future.timeout(const Duration(seconds: 3));
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('lost successful response recovers the same draft and key in a new controller and secure store', () async {
    final reports = _Reports()..loseResponse = true;
    final first = await _loaded(reports, store('account-a'));
    final controller = first.read(reportControllerProvider(subject).notifier);
    controller.setReason(ReportReason.harassment);
    await controller.submit('Details of the incident');
    expect(first.read(reportControllerProvider(subject)).phase, ReportPhase.failed);
    expect(reports.cases.length, 1);

    final relaunched = await _loaded(reports, store('account-a'));
    final restored = relaunched.read(reportControllerProvider(subject));
    expect(restored.reason, ReportReason.harassment);
    expect(restored.comment, 'Details of the incident');
    await relaunched.read(reportControllerProvider(subject).notifier).submit(restored.comment);
    expect(reports.keys, [reports.keys.first, reports.keys.first]);
    expect(reports.cases.length, 1);
    expect(relaunched.read(reportControllerProvider(subject)).phase, ReportPhase.done);
    expect(relaunched.read(reportControllerProvider(subject)).caseId, reports.cases.values.single);
  });

  test('completed case survives relaunch without resubmission and Done clears it', () async {
    final reports = _Reports();
    final first = await _loaded(reports, store('account-a'));
    first.read(reportControllerProvider(subject).notifier).setReason(ReportReason.fraud);
    await first.read(reportControllerProvider(subject).notifier).submit('');

    final attempts = store('account-a');
    final relaunched = await _loaded(reports, attempts);
    expect(relaunched.read(reportControllerProvider(subject)).phase, ReportPhase.done);
    expect(reports.keys.length, 1);
    await relaunched.read(reportControllerProvider(subject).notifier).acknowledge();
    expect(await attempts.read(subject), null);
  });

  test('report attempts are isolated by account and removed on logout', () async {
    final reports = _Reports()..loseResponse = true;
    final first = await _loaded(reports, store('account-a'));
    first.read(reportControllerProvider(subject).notifier).setReason(ReportReason.harassment);
    await first.read(reportControllerProvider(subject).notifier).submit('Private report');
    expect((await store('account-a').read(subject))!.draft.comment, 'Private report');
    expect(await store('account-b').read(subject), null);
    await SecureStore().clearTokens();
    expect(await store('account-a').read(subject), null);
  });

  test('a failed durable save never sends a report with an unrecoverable retry key', () async {
    final reports = _Reports();
    final first = await _loaded(reports, _FailingStore());
    first.read(reportControllerProvider(subject).notifier).setReason(ReportReason.fraud);
    await first.read(reportControllerProvider(subject).notifier).submit('Incident');
    expect(reports.keys, isEmpty);
    expect(first.read(reportControllerProvider(subject)).phase, ReportPhase.failed);
  });

  test('a save paused during account lookup cannot recreate a report draft after logout cleanup', () async {
    final secure = SecureStore();
    final owner = Completer<String?>();
    final attempts = ReportAttemptStore(secure, () => owner.future);
    const draft = ReportDraft(
      targetId: 'peer-7',
      reason: ReportReason.fraud,
      evidenceUploadIds: [],
      comment: 'Private report',
      subject: subject,
    );
    final saving = attempts.save(subject, const ReportAttempt(draft, '00000000-0000-4000-8000-000000000000'));
    await secure.clearTokens();
    owner.complete('account-a');
    await expectLater(saving, throwsA(isA<StorageFailure>()));
    expect(await store('account-a').read(subject), null);
  });

  testWidgets('restored report text is visible when the controller loads before the sheet mounts', (tester) async {
    final reports = _Reports()..loseResponse = true;
    final first = await _loaded(reports, store('account-a'));
    first.read(reportControllerProvider(subject).notifier).setReason(ReportReason.harassment);
    await first.read(reportControllerProvider(subject).notifier).submit('Restored incident details');
    final recovered = await _loaded(reports, store('account-a'));
    await pumpFrame(
      tester,
      UncontrolledProviderScope(
        container: recovered,
        child: ReportSheet(subject: subject, onClose: () {}, onDone: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Restored incident details'), findsOneWidget);
  });
}
