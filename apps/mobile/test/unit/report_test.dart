import 'dart:async';
import 'dart:convert';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:dilki_mobile/features/safety/data/blocks_repository.dart';
import 'package:dilki_mobile/features/safety/report/block_controller.dart';
import 'package:dilki_mobile/features/safety/report/data/report_repository.dart';
import 'package:dilki_mobile/features/safety/report/report_controller.dart';
import 'package:dilki_mobile/features/safety/report/report_screen.dart';
import 'package:dilki_mobile/features/safety/report/report_sheet.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

class _Server implements HttpClientAdapter {
  _Server(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    last = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ReportRemote _remote(_Server s) => ReportRemote(Dio(BaseOptions(baseUrl: 'http://mock.test'))..httpClientAdapter = s);

const _priya = ReportTarget(id: 'h_priya', name: 'Priya');
const _subject = ReportSubject(ReportContextKind.call, 'call_42');

class _FakeRepo implements ReportRepository {
  AppFailure? targetFailure;
  AppFailure? submitFailure;
  final drafts = <ReportDraft>[];
  final keys = <String>[];

  @override
  Future<ReportTarget> target(ReportSubject subject) async {
    if (targetFailure != null) throw targetFailure!;
    return _priya;
  }

  @override
  Future<String> submit(ReportDraft draft, {required String idempotencyKey}) async {
    drafts.add(draft);
    keys.add(idempotencyKey);
    if (submitFailure != null) throw submitFailure!;
    return 'RPT-1';
  }
}

class _FakeBlocks implements BlocksRepository {
  AppFailure? failure;
  final blocked = <String>[];

  @override
  Future<void> block(String userId) async {
    blocked.add(userId);
    if (failure != null) throw failure!;
  }

  @override
  Future<BlockedPage> list({String? cursor}) async => const BlockedPage(items: [], nextCursor: null);

  @override
  Future<void> unblock(String userId) async {}
}

class _FakePicker implements PhotoPicker {
  Uint8List? next = Uint8List.fromList([1, 2, 3]);
  bool fail = false;

  @override
  Future<Uint8List?> pick(PhotoSource source, {required int maxDimension, bool rearCamera = false}) async {
    if (fail) throw PlatformException(code: 'photo_access_denied');
    return next;
  }
}

class _FakeUploader implements Uploader {
  Completer<UploadStatus>? gate;
  UploadState result = UploadState.ready;
  AppFailure? failure;
  final purposes = <UploadPurpose>[];
  final sent = <Uint8List>[];
  var count = 0;

  @override
  Future<UploadStatus> upload({
    required UploadPurpose purpose,
    required Uint8List bytes,
    required String contentType,
    ValueChanged<double>? onProgress,
  }) async {
    purposes.add(purpose);
    sent.add(bytes);
    final id = 'upl_${++count}';
    onProgress?.call(0.5);
    final g = gate;
    if (g != null) return g.future;
    if (failure != null) throw failure!;
    return UploadStatus(uploadId: id, state: result);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Stands in for the JPEG re-encode: marks the bytes so a test can see they went through it.
Future<Uint8List> _fakeJpeg(Uint8List bytes) async => Uint8List.fromList([0xff, 0xd8, 0xff, ...bytes]);

ProviderContainer _container(
  _FakeRepo repo, {
  _FakePicker? picker,
  _FakeUploader? uploader,
  Future<Uint8List> Function(Uint8List)? encoder,
}) {
  final c = ProviderContainer(
    overrides: [
      reportRepositoryProvider.overrideWithValue(repo),
      photoPickerProvider.overrideWithValue(picker ?? _FakePicker()),
      uploaderProvider.overrideWithValue(uploader ?? _FakeUploader()),
      reportEvidenceEncoderProvider.overrideWithValue(encoder ?? _fakeJpeg),
    ],
  );
  addTearDown(c.dispose);
  c.listen(reportControllerProvider(_subject), (_, _) {});
  return c;
}

void main() {
  group('report data', () {
    test('the most specific context wins: 28 passes host and chat, the report is about the chat', () {
      expect(
        ReportSubject.fromParams({'host': 'H-1', 'chat': 'C-1'}),
        const ReportSubject(ReportContextKind.chat, 'C-1'),
      );
      expect(
        ReportSubject.fromParams({'chat': 'C-1', 'call': 'call_1'}),
        const ReportSubject(ReportContextKind.call, 'call_1'),
      );
    });

    test('ReportSubject.fromParams takes host, user, call or chat; blank or none is null', () {
      expect(ReportSubject.fromParams({'host': 'h1'}), const ReportSubject(ReportContextKind.profile, 'h1'));
      expect(
        ReportSubject.fromParams({'host': 'h1', 'action': 'block'}),
        const ReportSubject(ReportContextKind.profile, 'h1'),
      );
      expect(ReportSubject.fromParams({'user': 'u1'}), const ReportSubject(ReportContextKind.profile, 'u1'));
      expect(ReportSubject.fromParams({'call': 'c1'}), const ReportSubject(ReportContextKind.call, 'c1'));
      expect(ReportSubject.fromParams({'chat': 'ch1'}), const ReportSubject(ReportContextKind.chat, 'ch1'));
      expect(ReportSubject.fromParams({'host': ' '}), isNull);
      expect(ReportSubject.fromParams({}), isNull);
    });

    test('target maps; a missing or empty name is a ContractFailure', () async {
      final server = _Server(200, {
        'target': {'id': 'h_priya', 'name': 'Priya'},
      });
      final t = await _remote(server).target(_subject);
      expect((t.id, t.name), ('h_priya', 'Priya'));
      expect(server.last!.path, '/reports/target');
      expect(server.last!.queryParameters, {'context': 'CALL', 'id': 'call_42'});
      for (final bad in [
        {
          'target': {'id': 'h'},
        },
        {
          'target': {'id': 'h', 'name': ' '},
        },
        {'name': 'Priya'},
      ]) {
        await expectLater(_remote(_Server(200, bad)).target(_subject), throwsA(isA<ContractFailure>()));
      }
    });

    test('submit posts the draft with the Idempotency-Key and returns the case ID', () async {
      final server = _Server(201, {'case_id': 'RPT-20481'});
      const draft = ReportDraft(
        targetId: 'h_priya',
        reason: ReportReason.harassment,
        evidenceUploadIds: ['upl_1'],
        comment: null,
        subject: _subject,
      );
      expect(await _remote(server).submit(draft, idempotencyKey: 'k1'), 'RPT-20481');
      expect(server.last!.method, 'POST');
      expect(server.last!.path, '/reports');
      expect(server.last!.headers['Idempotency-Key'], 'k1');
      expect(server.last!.data, {
        'target_id': 'h_priya',
        'reason': 'HARASSMENT',
        'evidence_asset_ids': ['upl_1'],
        'comment': null,
        'context': {'kind': 'CALL', 'id': 'call_42'},
      });
      await expectLater(
        _remote(_Server(201, {'case_id': ''})).submit(draft, idempotencyKey: 'k'),
        throwsA(isA<ContractFailure>()),
      );
      await expectLater(
        _remote(
          _Server(500, {
            'error': {'code': 'SERVER_ERROR', 'message': 'x'},
          }),
        ).submit(draft, idempotencyKey: 'k'),
        throwsA(isA<AppFailure>()),
      );
    });
  });

  group('ReportController', () {
    ReportState read(ProviderContainer c) => c.read(reportControllerProvider(_subject));
    ReportController ctrl(ProviderContainer c) => c.read(reportControllerProvider(_subject).notifier);

    test('loads the target; a failure shows the error and Try again loads it', () async {
      final repo = _FakeRepo()..targetFailure = const NetworkFailure();
      final c = _container(repo);
      expect(read(c).target, isA<TargetLoading>());
      await pumpEventQueue();
      expect(read(c).target, isA<TargetFailed>());
      expect(read(c).canSubmit, isFalse);
      repo.targetFailure = null;
      await ctrl(c).loadTarget();
      expect((read(c).target as TargetLoaded).target.name, 'Priya');
    });

    test('Submit needs a reason; it sends the trimmed comment and ends in Success', () async {
      final repo = _FakeRepo();
      final c = _container(repo);
      await pumpEventQueue();
      expect(read(c).canSubmit, isFalse);
      await ctrl(c).submit('x');
      expect(repo.drafts, isEmpty);
      ctrl(c).setReason(ReportReason.fraud);
      expect(read(c).canSubmit, isTrue);
      await ctrl(c).submit('  asked for money  ');
      expect(read(c).phase, ReportPhase.done);
      expect(read(c).caseId, 'RPT-1');
      final d = repo.drafts.single;
      expect((d.targetId, d.reason, d.comment), ('h_priya', ReportReason.fraud, 'asked for money'));
      expect(d.evidenceUploadIds, isEmpty);
      ctrl(c).setReason(ReportReason.nudity);
      expect(read(c).reason, ReportReason.fraud, reason: 'done: the form is closed');
    });

    test('an empty comment is sent as null', () async {
      final repo = _FakeRepo();
      final c = _container(repo);
      await pumpEventQueue();
      ctrl(c).setReason(ReportReason.nudity);
      await ctrl(c).submit('   ');
      expect(repo.drafts.single.comment, isNull);
    });

    test('a failed submit shows Error; a retry of the same draft keeps the idempotency key', () async {
      final repo = _FakeRepo()..submitFailure = const NetworkFailure();
      final c = _container(repo);
      await pumpEventQueue();
      ctrl(c).setReason(ReportReason.harassment);
      await ctrl(c).submit('hi');
      expect(read(c).phase, ReportPhase.failed);
      expect(read(c).canSubmit, isTrue);
      await ctrl(c).submit('hi');
      expect(repo.keys[0], repo.keys[1]);
      await ctrl(c).submit('changed');
      expect(repo.keys[2], isNot(repo.keys[0]));
      repo.submitFailure = null;
      await ctrl(c).submit('changed');
      expect(repo.keys[3], repo.keys[2]);
      expect(read(c).phase, ReportPhase.done);
    });

    test('a double tap on Submit files once', () async {
      final repo = _FakeRepo();
      final c = _container(repo);
      await pumpEventQueue();
      ctrl(c).setReason(ReportReason.harassment);
      await Future.wait([ctrl(c).submit(''), ctrl(c).submit('')]);
      expect(repo.drafts.length, 1);
    });

    test('evidence is not available yet: picking a screenshot does nothing and no upload starts', () async {
      expect(ReportController.evidenceAvailable, isFalse);
      final repo = _FakeRepo();
      final uploader = _FakeUploader();
      final c = _container(repo, uploader: uploader);
      await pumpEventQueue();
      ctrl(c).setReason(ReportReason.harassment);
      await ctrl(c).pickScreenshot();
      expect(read(c).shot, isA<ShotNone>());
      expect(uploader.count, 0);
      await ctrl(c).submit('');
      expect(repo.drafts.single.evidenceUploadIds, isEmpty);
    });
  });

  group('BlockController', () {
    const profile = ReportSubject(ReportContextKind.profile, 'h_priya');

    ProviderContainer container(_FakeRepo repo, _FakeBlocks blocks) {
      final c = ProviderContainer(
        overrides: [
          reportRepositoryProvider.overrideWithValue(repo),
          blocksRepositoryProvider.overrideWithValue(blocks),
        ],
      );
      addTearDown(c.dispose);
      c.listen(blockControllerProvider(profile), (_, _) {});
      return c;
    }

    test('a double tap blocks once and the feed revision moves once', () async {
      final blocks = _FakeBlocks();
      final c = container(_FakeRepo(), blocks);
      await pumpEventQueue();
      expect(c.read(blockControllerProvider(profile)).phase, BlockPhase.confirm);
      final ctrl = c.read(blockControllerProvider(profile).notifier);
      await Future.wait([ctrl.block(), ctrl.block()]);
      expect(blocks.blocked, ['h_priya']);
      expect(c.read(blockControllerProvider(profile)).phase, BlockPhase.done);
      expect(c.read(blocksRevisionProvider), 1);
      await ctrl.block();
      expect(blocks.blocked.length, 1, reason: 'done: nothing more to block');
    });

    test('offline and server failures are told apart and do not move the revision', () async {
      final blocks = _FakeBlocks()..failure = const NetworkFailure();
      final c = container(_FakeRepo(), blocks);
      await pumpEventQueue();
      final ctrl = c.read(blockControllerProvider(profile).notifier);
      await ctrl.block();
      expect(c.read(blockControllerProvider(profile)).phase, BlockPhase.offline);
      blocks.failure = const ApiFailure(status: 500, code: 'SERVER_ERROR');
      await ctrl.block();
      expect(c.read(blockControllerProvider(profile)).phase, BlockPhase.failed);
      expect(c.read(blocksRevisionProvider), 0);
    });

    test('blocking waits for the person: nothing is sent while loading or after a failed load', () async {
      final repo = _FakeRepo()..targetFailure = const NetworkFailure();
      final blocks = _FakeBlocks();
      final c = container(repo, blocks);
      final ctrl = c.read(blockControllerProvider(profile).notifier);
      await ctrl.block();
      await pumpEventQueue();
      expect(c.read(blockControllerProvider(profile)).phase, BlockPhase.targetFailed);
      await ctrl.block();
      expect(blocks.blocked, isEmpty);
    });
  });

  group('39 screen', () {
    final en = lookupAppLocalizations(const Locale('en'));

    Future<_FakeRepo> pump(
      WidgetTester t, {
      String location = '/screen/39?host=h_priya',
      bool online = true,
      _FakeRepo? repo,
      _FakeUploader? uploader,
      _FakeBlocks? blocks,
    }) async {
      await loadAppFonts();
      t.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final r = repo ?? _FakeRepo();
      final router = GoRouter(
        initialLocation: '/screen/16',
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => switch (state.pathParameters['id']) {
              '39' => ReportScreen(params: state.uri.queryParameters),
              final id => Text('screen $id'),
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            reportRepositoryProvider.overrideWithValue(r),
            blocksRepositoryProvider.overrideWithValue(blocks ?? _FakeBlocks()),
            photoPickerProvider.overrideWithValue(_FakePicker()),
            uploaderProvider.overrideWithValue(uploader ?? _FakeUploader()),
            reportEvidenceEncoderProvider.overrideWithValue(_fakeJpeg),
            onlineProvider.overrideWith((ref) => Stream.value(online)),
          ],
          retry: (_, _) => null,
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
          ),
        ),
      );
      await t.pumpAndSettle();
      unawaited(router.push(location));
      await t.pumpAndSettle();
      return r;
    }

    testWidgets('pick a reason, submit, see the case, Done leaves for 13', (t) async {
      final repo = await pump(t);
      expect(find.text(en.reportTitle('Priya')), findsOneWidget);
      await t.tap(find.text(en.reportSubmit));
      await t.pump();
      expect(repo.drafts, isEmpty, reason: 'no reason yet: Submit is disabled');

      await t.tap(find.text(en.reportReasonUnderage));
      await t.enterText(find.byType(EditableText), 'Says she is 15');
      await t.tap(find.text(en.reportSubmit));
      await t.pumpAndSettle();
      expect(repo.drafts.single.reason, ReportReason.underage);
      expect(repo.drafts.single.subject, const ReportSubject(ReportContextKind.profile, 'h_priya'));
      expect(find.text(en.reportCaseId('RPT-1')), findsOneWidget);
      await t.tap(find.text(en.reportDone));
      await t.pumpAndSettle();
      expect(find.text('screen 13'), findsOneWidget);
    });

    testWidgets('Close goes back to the screen it came from', (t) async {
      await pump(t, location: '/screen/39?call=call_42');
      await t.tap(find.bySemanticsLabel(en.reportClose));
      await t.pumpAndSettle();
      expect(find.text('screen 16'), findsOneWidget);
    });

    Future<void> file(WidgetTester t) async {
      await t.tap(find.text(en.reportReasonHarassment));
      await t.pump();
      await t.tap(find.text(en.reportSubmit));
      await t.pumpAndSettle();
      expect(find.text(en.reportDone), findsOneWidget);
    }

    testWidgets('a call report hands back to the call: Done pops instead of going home', (t) async {
      await pump(t, location: '/screen/39?call=call_42');
      await file(t);
      await t.tap(find.text(en.reportDone));
      await t.pumpAndSettle();
      expect(find.text('screen 16'), findsOneWidget, reason: 'the stand-in for 19, which ends the call');
    });

    testWidgets('once filed, the scrim does what Done does (it used to pop back to the blocked person)', (t) async {
      await pump(t);
      await file(t);
      await t.tapAt(const Offset(195, 40));
      await t.pumpAndSettle();
      expect(find.text('screen 13'), findsOneWidget);
    });

    testWidgets('the screenshot tile is shown disabled with a note, and tapping it uploads nothing', (t) async {
      final uploader = _FakeUploader();
      final repo = await pump(t, uploader: uploader);
      expect(find.text(en.reportScreenshotUnavailable), findsOneWidget);
      expect(find.bySemanticsLabel(en.reportAddScreenshot), findsNothing);
      await t.tap(find.text(en.reportScreenshot));
      await t.pumpAndSettle();
      expect(uploader.count, 0);
      await t.tap(find.text(en.reportReasonHarassment));
      await t.pump();
      await t.tap(find.text(en.reportSubmit));
      await t.pumpAndSettle();
      expect(repo.drafts.single.evidenceUploadIds, isEmpty);
    });

    testWidgets('offline: the banner shows and Submit stays disabled', (t) async {
      final repo = await pump(t, online: false);
      expect(find.text(en.reportOffline), findsOneWidget);
      await t.tap(find.text(en.reportReasonFraud));
      await t.pump();
      await t.tap(find.text(en.reportSubmit));
      await t.pumpAndSettle();
      expect(repo.drafts, isEmpty);
    });

    testWidgets('16 Block asks to confirm without a reason, blocks without a report and leaves for 13', (t) async {
      final blocks = _FakeBlocks();
      final repo = await pump(t, location: '/screen/39?host=h_priya&action=block', blocks: blocks);
      expect(find.text(en.blockConfirmTitle('Priya')), findsOneWidget);
      expect(find.text(en.reportReasonHarassment), findsNothing, reason: 'no reason list');
      await t.tap(find.text(en.blockConfirm));
      await t.pumpAndSettle();
      expect(blocks.blocked, ['h_priya']);
      expect(repo.drafts, isEmpty, reason: 'blocking does not file a report');
      expect(find.text('screen 13'), findsOneWidget);
    });

    testWidgets('16 Block: Cancel goes back without blocking', (t) async {
      final blocks = _FakeBlocks();
      await pump(t, location: '/screen/39?host=h_priya&action=block', blocks: blocks);
      await t.tap(find.text(en.blockCancel));
      await t.pumpAndSettle();
      expect(blocks.blocked, isEmpty);
      expect(find.text('screen 16'), findsOneWidget);
    });

    testWidgets('16 Block: a failed block says so and stays, Block again then works', (t) async {
      final blocks = _FakeBlocks()..failure = const ApiFailure(status: 500, code: 'SERVER_ERROR');
      await pump(t, location: '/screen/39?host=h_priya&action=block', blocks: blocks);
      await t.tap(find.text(en.blockConfirm));
      await t.pumpAndSettle();
      expect(find.textContaining(en.blockFailed('Priya')), findsOneWidget);
      expect(find.text('screen 13'), findsNothing);
      blocks.failure = null;
      await t.tap(find.text(en.blockConfirm));
      await t.pumpAndSettle();
      expect(blocks.blocked, ['h_priya', 'h_priya']);
      expect(find.text('screen 13'), findsOneWidget);
    });

    testWidgets('16 Block offline: the message shows and Block stays disabled', (t) async {
      final blocks = _FakeBlocks();
      await pump(t, location: '/screen/39?host=h_priya&action=block', online: false, blocks: blocks);
      expect(find.text(en.blockFailedOffline('Priya')), findsOneWidget);
      await t.tap(find.text(en.blockConfirm));
      await t.pumpAndSettle();
      expect(blocks.blocked, isEmpty);
    });

    testWidgets('16 Block: a person that cannot be loaded shows Try again', (t) async {
      final repo = _FakeRepo()..targetFailure = const NetworkFailure();
      await pump(t, location: '/screen/39?host=h_priya&action=block', repo: repo);
      expect(find.text(en.reportTargetFailed), findsOneWidget);
      repo.targetFailure = null;
      await t.tap(find.text(en.reportRetry));
      await t.pumpAndSettle();
      expect(find.text(en.blockConfirmTitle('Priya')), findsOneWidget);
    });

    testWidgets('a link without a person shows the broken-link state', (t) async {
      await pump(t, location: '/screen/39?action=block');
      expect(find.text(en.reportMissingTitle), findsOneWidget);
      await t.tap(find.text(en.reportGoBack));
      await t.pumpAndSettle();
      expect(find.text('screen 16'), findsOneWidget);
    });

    testWidgets('showReportSheet completes with true after a report', (t) async {
      await loadAppFonts();
      t.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      bool? result;
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            reportRepositoryProvider.overrideWithValue(_FakeRepo()),
            onlineProvider.overrideWith((ref) => Stream.value(true)),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: GestureDetector(
                    onTap: () async => result = await showReportSheet(context, _subject),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tap(find.text(en.reportReasonHarassment));
      await t.pump();
      await t.tap(find.text(en.reportSubmit));
      await t.pumpAndSettle();
      await t.tap(find.text(en.reportDone));
      await t.pumpAndSettle();
      expect(result, isTrue);
    });
  });
}
