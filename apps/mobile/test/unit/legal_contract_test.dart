import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/legal/data/legal_api.dart';
import 'package:dilki_mobile/features/legal/data/legal_models.dart';
import 'package:dilki_mobile/features/legal/legal_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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

class _Adapter implements HttpClientAdapter {
  final sent = <RequestOptions>[];
  Map<String, Object?> document = _document();
  bool mismatch = false;
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream, Future<void>? cancel) async {
    sent.add(options);
    final accepting = options.method == 'POST';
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

  ProviderContainer container() {
    final result = ProviderContainer(
      overrides: [legalApiProvider.overrideWithValue(api), savedLocaleCodeProvider.overrideWithValue('hi')],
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
    expect(await controller.accept(), isNull);
    final state = await _loaded(c, args);
    expect(state.agreed, isFalse);
    expect((state.content as LegalReady).document.version, '3.3');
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
}
