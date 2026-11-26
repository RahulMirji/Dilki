import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/legal/data/legal_api.dart';
import 'package:dilki_mobile/features/legal/data/legal_models.dart';
import 'package:dilki_mobile/features/legal/legal_controller.dart';
import 'package:dilki_mobile/features/legal/legal_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/frame_harness.dart';

Map<String, Object?> _document({String version = '3.2', String? locale = 'en'}) => {
  'type': 'terms',
  'version': version,
  'title': 'Test Terms',
  'effective_date': '2026-11-25',
  'published_at': '2026-11-25T00:00:00.000Z',
  'locale': ?locale,
  'blocks': [
    {'type': 'heading', 'text': 'Test heading'},
    {'type': 'paragraph', 'text': 'Test paragraph'},
    {
      'type': 'list',
      'items': ['Test item'],
    },
  ],
};
const _session = {
  'status': 'ACTIVE',
  'role': 'USER',
  'onboarding_step': 'GENDER',
  'legal_acceptance_required': false,
  'strike_pending': false,
  'restriction': null,
  'deletion': null,
};

class _Auth extends Mock implements AuthRepository {}

class _Store extends Mock implements SecureStore {}

class _Adapter implements HttpClientAdapter {
  final sent = <RequestOptions>[];
  Map<String, Object?> document = _document();
  bool mismatch = false;
  bool cacheOldDocument = false;
  int? acceptanceStatus;
  Completer<void>? acceptanceGate;
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream, Future<void>? cancel) async {
    sent.add(options);
    final accepting = options.method == 'POST';
    if (accepting) await acceptanceGate?.future;
    if (accepting && acceptanceStatus != null) {
      return _json(acceptanceStatus!, {
        'error': {
          'code': acceptanceStatus == 403 ? 'ACCOUNT_RESTRICTED' : 'AUTH_UNAUTHENTICATED',
          'message': 'Session changed',
        },
      });
    }
    if (!accepting && cacheOldDocument && options.headers['Cache-Control'] != 'no-cache') {
      return _json(200, _document());
    }
    if (accepting && mismatch) {
      document = _document(version: '3.3');
      return _json(409, {
        'error': {'code': 'LEGAL_VERSION_MISMATCH', 'message': 'Terms changed'},
      });
    }
    return _json(200, accepting ? {'session': _session} : document);
  }

  ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
  @override
  void close({bool force = false}) {}
}

Future<LegalState> _loaded(ProviderContainer container, LegalArgs args) {
  final ready = Completer<LegalState>();
  final subscription = container.listen(legalControllerProvider(args), (_, next) {
    if (next.content is! LegalLoading && !ready.isCompleted) ready.complete(next);
  }, fireImmediately: true);
  return ready.future.timeout(const Duration(seconds: 5)).whenComplete(subscription.close);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Adapter adapter;
  late LegalApi api;
  setUp(() {
    adapter = _Adapter();
    api = LegalApi(Dio(BaseOptions(baseUrl: 'https://api.test/v1'))..httpClientAdapter = adapter);
  });

  test('generated document calls encode the path, send language and remain public', () async {
    final fetched = await api.document('terms', 'hi');
    expect(adapter.sent.single.path, '/legal/terms');
    expect(adapter.sent.single.queryParameters, {'lang': 'hi'});
    expect(adapter.sent.single.extra['auth'], isFalse);
    expect(adapter.sent.single.headers['Cache-Control'], 'no-cache');
    expect(fetched.document.locale, 'en');
    await api.document('terms/../privacy?x=y', 'en');
    expect(adapter.sent.last.path, '/legal/terms%2F..%2Fprivacy%3Fx%3Dy');
  });

  test('accept submits the displayed version with authentication and returns the next screen', () async {
    final session = await api.accept('terms', '3.2');
    expect(adapter.sent.single.path, '/legal/accept');
    expect(adapter.sent.single.data, {'type': 'terms', 'version': '3.2'});
    expect(adapter.sent.single.extra['auth'], isTrue);
    expect(session.legalAcceptanceRequired, isFalse);
    expect(session.onboardingStep, OnboardingStep.gender);
    expect(screenForSession(session), '04');
  });

  test('documents retain draft/mock compatibility and reject unknown content blocks', () {
    expect(LegalDocument.fromJson(_document(locale: null)).locale, isNull);
    expect(LegalDocument.fromJson(_document()).blocks, hasLength(3));
    expect(
      () => LegalDocument.fromJson({
        ..._document(),
        'blocks': [
          {'type': 'unknown', 'text': 'Cannot omit this'},
        ],
      }),
      throwsA(isA<ContractFailure>()),
    );
  });

  ProviderContainer container({AuthRepository? auth, SecureStore? store}) {
    final result = ProviderContainer(
      overrides: [
        legalApiProvider.overrideWithValue(api),
        savedLocaleCodeProvider.overrideWithValue('hi'),
        if (auth != null) authRepositoryProvider.overrideWithValue(auth),
        if (store != null) secureStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(result.dispose);
    return result;
  }

  const args = LegalArgs(type: 'terms', blocking: true);

  test('English fallback updates document language without changing the app language', () async {
    final c = container();
    final state = await _loaded(c, args);
    expect(state.language, 'en');
    expect(c.read(localeControllerProvider).languageCode, 'hi');
    expect(adapter.sent.single.queryParameters, {'lang': 'hi'});
  });

  test('consent requires a loaded document and an explicit checkbox before submission', () async {
    final c = container();
    final keepAlive = c.listen(legalControllerProvider(args), (_, _) {});
    addTearDown(keepAlive.close);
    await _loaded(c, args);
    final controller = c.read(legalControllerProvider(args).notifier);
    expect(await controller.accept(), isNull);
    expect(adapter.sent.where((request) => request.method == 'POST'), isEmpty);
    controller.setAgreed(true);
    expect(screenForSession((await controller.accept())!), '04');
    expect(adapter.sent.last.data, {'type': 'terms', 'version': '3.2'});
  });

  test('a stale version reloads new terms and requires fresh agreement', () async {
    final c = container();
    final keepAlive = c.listen(legalControllerProvider(args), (_, _) {});
    addTearDown(keepAlive.close);
    await _loaded(c, args);
    final controller = c.read(legalControllerProvider(args).notifier)..setAgreed(true);
    adapter.mismatch = true;
    adapter.cacheOldDocument = true;
    expect(await controller.accept(), isNull);
    final state = await _loaded(c, args);
    expect(state.agreed, isFalse);
    expect((state.content as LegalReady).document.version, '3.3');
    expect(adapter.sent.last.headers['Cache-Control'], 'no-cache');
    expect(controller.canAccept, isFalse);
  });

  test('changing language or retrying invalidates the previous checkbox', () async {
    final c = container();
    final keepAlive = c.listen(legalControllerProvider(args), (_, _) {});
    addTearDown(keepAlive.close);
    await _loaded(c, args);
    final controller = c.read(legalControllerProvider(args).notifier)..setAgreed(true);
    controller.selectLanguage('hi');
    expect(c.read(legalControllerProvider(args)).agreed, isFalse);
    await _loaded(c, args);
    controller.setAgreed(true);
    controller.retry();
    expect(c.read(legalControllerProvider(args)).agreed, isFalse);
    await _loaded(c, args);
  });

  test('language, retry and checkbox actions cannot change an in-flight acceptance', () async {
    final c = container();
    final keepAlive = c.listen(legalControllerProvider(args), (_, _) {});
    addTearDown(keepAlive.close);
    await _loaded(c, args);
    final controller = c.read(legalControllerProvider(args).notifier)..setAgreed(true);
    adapter.acceptanceGate = Completer<void>();
    final result = controller.accept();
    await Future<void>.delayed(Duration.zero);
    expect(c.read(legalControllerProvider(args)).accepting, isTrue);
    final before = adapter.sent.length;
    controller.selectLanguage('hi');
    controller.retry();
    controller.setAgreed(false);
    expect(c.read(legalControllerProvider(args)).language, 'en');
    expect(c.read(legalControllerProvider(args)).agreed, isTrue);
    expect(adapter.sent.length, before);
    expect(await controller.accept(), isNull);
    adapter.acceptanceGate!.complete();
    expect(screenForSession((await result)!), '04');
    expect(adapter.sent.where((request) => request.method == 'POST'), hasLength(1));
  });

  for (final status in [401, 403]) {
    test('acceptance $status reloads current account state for the existing router', () async {
      final auth = _Auth();
      const suspended = SessionInfo(
        status: AccountStatus.suspended,
        role: UserRole.user,
        onboardingStep: OnboardingStep.gender,
        legalAcceptanceRequired: true,
        strikePending: false,
      );
      when(auth.getSession).thenAnswer((_) async => suspended);
      final c = container(auth: auth);
      final keepAlive = c.listen(legalControllerProvider(args), (_, _) {});
      addTearDown(keepAlive.close);
      await _loaded(c, args);
      final controller = c.read(legalControllerProvider(args).notifier)..setAgreed(true);
      adapter.acceptanceStatus = status;
      expect(await controller.accept(), same(suspended));
      expect(c.read(legalControllerProvider(args)).accepting, isFalse);
      expect(c.read(legalControllerProvider(args)).agreed, isFalse);
      verify(auth.getSession).called(1);
    });
  }

  test('acceptance followed by a rejected session signs out locally', () async {
    final auth = _Auth(), store = _Store();
    when(auth.getSession).thenThrow(const ApiFailure(status: 401, code: 'AUTH_UNAUTHENTICATED'));
    when(store.clearTokens).thenAnswer((_) async {});
    final c = container(auth: auth, store: store);
    c
        .read(sessionProvider.notifier)
        .set(
          const SessionInfo(
            status: AccountStatus.active,
            role: UserRole.user,
            onboardingStep: OnboardingStep.gender,
            legalAcceptanceRequired: true,
            strikePending: false,
          ),
        );
    final keepAlive = c.listen(legalControllerProvider(args), (_, _) {});
    addTearDown(keepAlive.close);
    await _loaded(c, args);
    final controller = c.read(legalControllerProvider(args).notifier)..setAgreed(true);
    adapter.acceptanceStatus = 401;
    expect(await controller.accept(), isNull);
    expect(c.read(sessionProvider), isNull);
    verify(store.clearTokens).called(1);
  });

  test('terms English and Hindi fixtures share version 3.2 and all 5 points cleanly', () {
    for (final file in ['terms_en.json', 'terms_hi.json']) {
      final raw = File('test/fixtures/legal/$file').readAsStringSync();
      expect(raw, isNot(contains('[Local sample]')));
      expect(raw, isNot(contains('LOCAL TEST SAMPLE')));
      expect(raw, isNot(contains('फ्रेंडू')));
      final doc = LegalDocument.fromJson(jsonDecode(raw));
      expect(doc.version, '3.2');
      expect(doc.blocks, hasLength(10));
      for (var i = 0; i < 5; i++) {
        expect((doc.blocks[i * 2] as LegalHeading).text, startsWith('${i + 1}. '));
        expect((doc.blocks[i * 2 + 1] as LegalParagraph).text, isNotEmpty);
      }
    }
  });

  testWidgets('legal viewer shows H2 title and version in the top header without the updated-terms banner', (
    tester,
  ) async {
    final doc = LegalDocument.fromJson(jsonDecode(File('test/fixtures/legal/terms_en.json').readAsStringSync()));
    final en = lookupAppLocalizations(const Locale('en'));
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await pumpFrame(
      tester,
      Scaffold(
        body: LegalView(
          title: en.legalTitleTerms,
          blocking: true,
          language: 'en',
          large: false,
          content: LegalReady(doc),
          progress: 0,
          scrollController: scroll,
          onLanguage: (_) {},
          onTextSize: (_) {},
          onRetry: () {},
          onAgree: (_) {},
        ),
      ),
    );
    expect(find.byType(PersistentBanner), findsNothing);
    expect(find.textContaining("We've updated our Terms"), findsNothing);
    expect(find.text('Updated Terms'), findsNothing);
    final title = find.text('Terms of Service');
    final version = find.textContaining('Version 3.2');
    expect(title, findsOneWidget);
    expect(version, findsOneWidget);
    expect(tester.getCenter(title).dx, closeTo(195, 1));
    expect(tester.getCenter(version).dx, closeTo(195, 1));
    expect(find.text('5. Hosts'), findsOneWidget);
  });
}
