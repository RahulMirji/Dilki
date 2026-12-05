import 'dart:async';
import 'dart:convert';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/wallet/store/data/razorpay_purchases.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Orders implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final statuses = <String>[];
  bool timeout = false;
  bool nativeCheckout = false;
  Completer<void>? closeGate;
  Completer<void>? createGate;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.path.endsWith('/orders')) await createGate?.future;
    if (options.path.endsWith('/checkout/close')) {
      await closeGate?.future;
      return ResponseBody.fromString(
        jsonEncode({
          'order': {'id': 'local-order', 'status': 'PENDING'},
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (timeout) {
      timeout = false;
      throw DioException(requestOptions: options, type: DioExceptionType.receiveTimeout);
    }
    return ResponseBody.fromString(
      jsonEncode({
        'order': {'id': 'local-order', 'status': statuses.removeAt(0)},
        'checkout': nativeCheckout
            ? {'key': 'rzp_test_example', 'order_id': 'order_example', 'amount': 6200, 'currency': 'INR'}
            : null,
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('external wallet selection resolves promptly and releases only the checkout slot', () async {
    const channel = MethodChannel('razorpay_flutter');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (method) async {
      expect(method.method, 'open');
      return {'type': 2, 'data': {'external_wallet': 'test-wallet'}};
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    final adapter = _Orders()..nativeCheckout = true..statuses.add('PENDING');
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    final purchases = RazorpayPurchases(dio);
    addTearDown(dio.close); addTearDown(purchases.dispose);
    expect(await purchases.purchase('starter').timeout(const Duration(seconds: 1)), 'local-order');
    expect(adapter.requests.where((r) => r.path.endsWith('/checkout/close')), hasLength(1));
  });

  test('disposing during order creation cannot launch checkout for a retired account', () async {
    const channel = MethodChannel('razorpay_flutter');
    var opens = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (method) async { opens++; return null; });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    final gate = Completer<void>();
    final adapter = _Orders()..nativeCheckout = true..createGate = gate..statuses.add('PENDING');
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    final purchases = RazorpayPurchases(dio, expectedAccountId: 'retired-account');
    addTearDown(dio.close);
    final purchase = purchases.purchase('starter');
    await pumpEventQueue(); purchases.dispose(); gate.complete();
    expect(await purchase, 'local-order'); expect(opens, 0);
    expect(adapter.requests.last.extra['expectedAccountId'], 'retired-account');
    expect(adapter.requests.last.path, endsWith('/checkout/close'));
  });

  test('a timed-out native invocation drains before another order can open', () async {
    const channel = MethodChannel('razorpay_flutter'), host = MethodChannel('in.dilki.mobile/checkout');
    final native = Completer<Map<String, Object?>>();
    var opens = 0, dismissals = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (method) async {
      expect(method.method, 'open'); opens++;
      if (opens == 1) return native.future;
      return {'type': 1, 'data': {'message': 'closed'}};
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(host, (method) async { dismissals++; return true; });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(host, null);
    });
    final adapter = _Orders()..nativeCheckout = true..statuses.addAll(['PENDING', 'PENDING']);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    final purchases = RazorpayPurchases(dio, checkoutTimeout: const Duration(milliseconds: 20));
    addTearDown(dio.close); addTearDown(purchases.dispose);
    expect(await purchases.purchase('starter'), 'local-order'); expect(dismissals, 1);
    await expectLater(purchases.purchase('starter'), throwsA(isA<ApiFailure>()));
    expect(opens, 1);
    native.complete({'type': 0, 'data': {'razorpay_payment_id': 'pay_old', 'razorpay_order_id': 'order_example', 'razorpay_signature': 'old'}});
    await pumpEventQueue();
    expect(adapter.requests.where((r) => r.path.endsWith('/verify')), isEmpty);
    expect(await purchases.purchase('starter'), 'local-order'); expect(opens, 2);
  });

  test('resuming a quoted checkout sends only the original quote and opens a recoverable failed order', () async {
    const channel = MethodChannel('razorpay_flutter');
    var opens = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (method) async {
      if (method.method == 'open') {
        opens++;
        return {
          'type': 1,
          'data': {'code': 2, 'message': 'dismissed'},
        };
      }
      return null;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
    );
    final adapter = _Orders()..nativeCheckout = true;
    adapter.statuses.addAll(['PENDING', 'FAILED']);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    final purchases = RazorpayPurchases(dio, expectedAccountId: 'account');
    addTearDown(dio.close);
    addTearDown(purchases.dispose);
    expect(await purchases.purchaseQuote('original-quote'), 'local-order');
    expect(await purchases.purchaseQuote('original-quote'), 'local-order');
    final orders = adapter.requests.where((r) => r.path.endsWith('/orders')).toList();
    expect(orders, hasLength(2));
    expect(orders.every((r) => mapEquals(r.data as Map, {'quote_id': 'original-quote'})), isTrue);
    expect(opens, 2);
  });

  test('Checkout preloads once without creating an order, and warm-up failure remains optional', () async {
    var calls = 0;
    const channel = MethodChannel('in.dilki.mobile/checkout');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (method) async {
      expect(method.method, 'preload');
      calls++;
      throw PlatformException(code: 'unavailable');
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
    );
    final adapter = _Orders()..statuses.add('SUCCEEDED');
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    final purchases = RazorpayPurchases(dio);
    addTearDown(dio.close);
    addTearDown(purchases.dispose);
    await purchases.prepare();
    await purchases.prepare();
    expect(calls, 1);
    expect(adapter.requests, isEmpty);
    expect(await purchases.purchase('starter'), 'local-order');
  });

  test('recovered terminal orders release the purchase key so the same bundle can be bought again', () async {
    final adapter = _Orders()..statuses.addAll(['PENDING', 'SUCCEEDED', 'PENDING', 'FAILED', 'PENDING']);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    final purchases = RazorpayPurchases(dio, expectedAccountId: 'local-account');
    addTearDown(dio.close);
    addTearDown(purchases.dispose);
    for (var i = 0; i < 5; i++) {
      expect(await purchases.purchase('starter'), 'local-order');
    }
    final keys = adapter.requests.map((r) => r.headers['Idempotency-Key']).toList();
    expect(keys[0], keys[1]);
    expect(keys[2], isNot(keys[1]));
    expect(keys[2], keys[3]);
    expect(keys[4], isNot(keys[3]));
    expect(adapter.requests.every((r) => r.extra['expectedAccountId'] == 'local-account'), isTrue);
  });

  for (final failed in [true, false]) {
    test(
      'native ${failed ? 'dismissal releases only the checkout slot' : 'success does not release a checkout slot'}',
      () async {
        const channel = MethodChannel('razorpay_flutter');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
          method,
        ) async {
          if (method.method == 'resync') return null;
          if (method.method == 'open') {
            return {
              'type': failed ? 1 : 0,
              'data': failed ? {'code': 2, 'message': 'dismissed'} : <String, Object?>{},
            };
          }
          return null;
        });
        addTearDown(
          () =>
              TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
        );
        final adapter = _Orders()..nativeCheckout = true;
        adapter.statuses.add('PENDING');
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
        final purchases = RazorpayPurchases(dio, expectedAccountId: 'account');
        addTearDown(dio.close);
        addTearDown(purchases.dispose);
        expect(await purchases.purchase('starter'), 'local-order');
        await pumpEventQueue();
        final releases = adapter.requests.where((r) => r.path.endsWith('/checkout/close')).toList();
        expect(releases, hasLength(failed ? 1 : 0));
        if (failed) expect(releases.single.extra['expectedAccountId'], 'account');
      },
    );
  }

  test('dismissal waits for the server close before opening the result screen', () async {
    const channel = MethodChannel('razorpay_flutter');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (method) async {
      if (method.method == 'open') {
        return {
          'type': 1,
          'data': {'code': 2, 'message': 'closed'},
        };
      }
      return null;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
    );
    final gate = Completer<void>();
    final adapter = _Orders()
      ..nativeCheckout = true
      ..closeGate = gate;
    adapter.statuses.add('PENDING');
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    final purchases = RazorpayPurchases(dio);
    addTearDown(dio.close);
    addTearDown(purchases.dispose);
    var completed = false;
    final purchase = purchases.purchase('starter').then((id) {
      completed = true;
      return id;
    });
    await pumpEventQueue();
    expect(adapter.requests.any((r) => r.path.endsWith('/checkout/close')), isTrue);
    expect(completed, isFalse);
    gate.complete();
    expect(await purchase, 'local-order');
  });

  test('an uncertain create response retains its original purchase key', () async {
    final adapter = _Orders()..timeout = true;
    adapter.statuses.add('SUCCEEDED');
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    final purchases = RazorpayPurchases(dio);
    addTearDown(dio.close);
    addTearDown(purchases.dispose);
    await expectLater(purchases.purchase('starter'), throwsA(isA<DioException>()));
    expect(await purchases.purchase('starter'), 'local-order');
    expect(adapter.requests[0].headers['Idempotency-Key'], adapter.requests[1].headers['Idempotency-Key']);
  });

  test('a test-bank rate limit releases loading and blocks rapid repeat checkout for one minute', () async {
    const channel = MethodChannel('razorpay_flutter');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (method) async {
      if (method.method == 'open') {
        return {
          'type': 1,
          'data': {'code': 0, 'message': 'DILKI_CHECKOUT_RATE_LIMITED'},
        };
      }
      return null;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
    );
    var now = DateTime(2026, 12, 4);
    final adapter = _Orders()..nativeCheckout = true;
    adapter.statuses.addAll(['PENDING', 'PENDING']);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    final purchases = RazorpayPurchases(dio, now: () => now);
    addTearDown(dio.close);
    addTearDown(purchases.dispose);
    final busy = isA<ApiFailure>().having((e) => e.code, 'code', 'PAYMENT_PROVIDER_RATE_LIMITED');
    await expectLater(purchases.purchase('starter'), throwsA(busy));
    expect(adapter.requests.where((r) => r.path.endsWith('/checkout/close')), hasLength(1));
    final requestCount = adapter.requests.length;
    await expectLater(purchases.purchase('another-bundle'), throwsA(busy));
    expect(adapter.requests.length, requestCount);
    now = now.add(const Duration(seconds: 61));
    await expectLater(purchases.purchase('starter'), throwsA(busy));
    final creates = adapter.requests.where((r) => r.path == '/wallet/orders').toList();
    expect(creates, hasLength(2));
    expect(creates.first.headers['Idempotency-Key'], isNot(creates.last.headers['Idempotency-Key']));
  });

  testWidgets('the checkout watchdog dismisses the native overlay before releasing loading', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    const sdk = MethodChannel('razorpay_flutter');
    const host = MethodChannel('in.dilki.mobile/checkout');
    final nativeResult = Completer<Object?>();
    var dismissed = false;
    var opened = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(sdk, (method) async {
      if (method.method == 'open') {
        opened = true;
        return nativeResult.future;
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(host, (method) async {
      expectSync(method.method, 'dismiss');
      dismissed = true;
      return true;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(sdk, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(host, null);
    });
    final adapter = _Orders()..nativeCheckout = true;
    adapter.statuses.add('PENDING');
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    final purchases = RazorpayPurchases(dio);
    addTearDown(dio.close);
    addTearDown(purchases.dispose);
    final purchase = purchases.purchase('starter');
    for (var i = 0; i < 10 && !opened; i++) {
      await t.pump(const Duration(milliseconds: 1));
    }
    expect(opened, isTrue);
    expect(defaultTargetPlatform, TargetPlatform.android);
    await t.pump(const Duration(minutes: 10));
    await t.pump();
    expect(await purchase, 'local-order');
    expect(dismissed, isTrue);
    nativeResult.complete({
      'type': 1,
      'data': {'code': 2, 'message': 'closed'},
    });
    await t.pump();
    debugDefaultTargetPlatformOverride = null;
  });
}
