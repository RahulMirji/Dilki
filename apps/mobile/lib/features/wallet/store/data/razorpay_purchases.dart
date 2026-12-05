import 'dart:async';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

/// Native replies carry evidence only. The server owns capture and wallet fulfillment.
class RazorpayPurchases implements StorePurchases, PreparedStorePurchases, QuotedStorePurchases {
  RazorpayPurchases(
    this.dio, {
    this.expectedAccountId,
    DateTime Function()? now,
    this.checkoutTimeout = const Duration(minutes: 10),
  }) : _now = now ?? DateTime.now;
  final Dio dio;
  final String? expectedAccountId;
  final DateTime Function() _now;
  final Duration checkoutTimeout;
  static const _native = MethodChannel('razorpay_flutter');
  // The plugin has one native pending result, shared across account adapters.
  // Never replace it while an old Checkout is still closing.
  static Future<Object?>? _nativeFlight;
  DateTime? _retryAfter;
  final Map<String, String> _attempts = {};
  Completer<String>? _pending;
  String? _orderId;
  bool _closed = false;
  Options get _options => Options(extra: {if (expectedAccountId != null) 'expectedAccountId': expectedAccountId});
  Future<void>? _warming;
  @override
  Future<void> prepare() => _warming ??= _prepare();
  Future<void> _prepare() async {
    if (_closed || kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await const MethodChannel('in.dilki.mobile/checkout').invokeMethod<void>('preload');
    } on Object {
      // Preloading is optional; normal Checkout remains available after any warm-up failure.
    }
  }

  @override
  Future<String> purchase(String bundleId) => _purchase(bundleId, {'bundle_id': bundleId});
  @override
  Future<String> purchaseQuote(String quoteId) => _purchase('quote:$quoteId', {'quote_id': quoteId});

  Future<String> _purchase(String bundleId, Map<String, Object?> body) async {
    if (_closed || _pending != null) throw StateError('A purchase is already running.');
    if (_nativeFlight != null) throw _providerBusy;
    if (_retryAfter?.isAfter(_now()) ?? false) throw _providerBusy;
    if (kIsWeb || !{TargetPlatform.android, TargetPlatform.iOS}.contains(defaultTargetPlatform)) {
      throw UnsupportedError('Checkout requires Android or iOS.');
    }
    final completion = Completer<String>();
    _pending = completion;
    try {
      final key = _attempts.putIfAbsent(bundleId, () => const Uuid().v4());
      final result = await dio.post<Object?>(
        '/wallet/orders',
        data: body,
        options: Options(headers: {'Idempotency-Key': key}, extra: _options.extra),
      );
      final data = Json.of(result.data), order = data.obj('order');
      final id = order.str('id');
      _orderId = id;
      if (_closed) {
        await _closeCheckout(id);
        return id;
      }
      final checkout = data.objOrNull('checkout');
      if (order.str('status') == 'SUCCEEDED' || (order.str('status') == 'FAILED' && checkout == null)) {
        _attempts.remove(bundleId);
        return id;
      }
      // Unknown provider creation retains the same key for safe receipt recovery.
      if (checkout == null) return id;
      checkout.str('key');
      if (checkout.integer('amount') <= 0 || checkout.str('currency') != 'INR') throw const ContractFailure('Invalid Checkout amount');
      if (_nativeFlight != null) {
        await _closeCheckout(id);
        throw _providerBusy;
      }
      final native = _native.invokeMethod<Object?>('open', {
        ...checkout.raw,
        'retry': {'enabled': false},
        'timeout': 600,
      });
      _nativeFlight = native;
      unawaited(
        native.then<void>(
          (_) {
            if (identical(_nativeFlight, native)) _nativeFlight = null;
          },
          onError: (Object error, StackTrace stack) {
            if (identical(_nativeFlight, native)) _nativeFlight = null;
          },
        ),
      );
      // Await this invocation directly. SDK event registration resyncs a global
      // pending reply, which can otherwise attach an old response to a new order.
      unawaited(_receive(native, id, checkout.str('order_id'), completion, bundleId));
      final completed = await completion.future.timeout(
        checkoutTimeout,
        onTimeout: () async {
          await _dismissNative();
          await _closeCheckout(id);
          return id;
        },
      );
      _attempts.remove(bundleId);
      return completed;
    } finally {
      if (identical(_pending, completion)) {
        _pending = null;
        _orderId = null;
      }
    }
  }

  Future<void> _receive(
    Future<Object?> native,
    String id,
    String providerOrder,
    Completer<String> completion,
    String bundleId,
  ) async {
    try {
      final result = Json.of(await native);
      if (_closed || !identical(_pending, completion) || completion.isCompleted) return;
      final type = result.integer('type'), data = result.obj('data');
      if (type == 0) {
        final payment = data.strOrNull('razorpay_payment_id'), signature = data.strOrNull('razorpay_signature');
        if (data.strOrNull('razorpay_order_id') == providerOrder && payment != null && signature != null) {
          try {
            await dio.post<Object?>(
              '/wallet/orders/$id/verify',
              data: {'razorpay_payment_id': payment, 'razorpay_signature': signature},
              options: _options,
            );
          } on Object {
            // The result screen and server reconciler recover a missing/late verification response.
          }
        }
      } else {
        // A dismissed/failed attempt can still be captured later; recover its server order.
        // External-wallet selection also finishes native Checkout and must resolve promptly.
        await _closeCheckout(id);
        final message = data.strOrNull('message');
        if (message == 'DILKI_CHECKOUT_RATE_LIMITED' || message?.trim().toLowerCase() == 'too many requests') {
          _retryAfter = _now().add(const Duration(minutes: 1));
          _attempts.remove(bundleId);
          if (!completion.isCompleted) completion.completeError(_providerBusy);
          return;
        }
      }
      if (!completion.isCompleted) completion.complete(id);
    } on Object catch (error) {
      if (!_closed && identical(_pending, completion) && !completion.isCompleted) {
        await _closeCheckout(id);
        if (!_closed && identical(_pending, completion) && !completion.isCompleted) {
          completion.completeError(AppFailure.from(error));
        }
      }
    }
  }

  static const _providerBusy = ApiFailure(
    code: 'PAYMENT_PROVIDER_RATE_LIMITED',
    status: 429,
    retryAfter: Duration(minutes: 1),
  );
  Future<void> _dismissNative() async {
    try {
      await const MethodChannel(
        'in.dilki.mobile/checkout',
      ).invokeMethod<bool>('dismiss').timeout(const Duration(seconds: 2));
    } on Object {
      // Older app hosts may not support closing the native Checkout activity.
    }
  }

  Future<void> _closeCheckout(String id) async {
    try {
      await dio
          .post<Object?>('/wallet/orders/$id/checkout/close', data: const <String, Object?>{}, options: _options)
          .timeout(const Duration(seconds: 8));
    } on Object {
      // The server timeout releases an abandoned slot if this optional notification is lost.
    }
  }

  void dispose() {
    _closed = true;
    final id = _orderId;
    if (id != null) {
      unawaited(_dismissNative());
      unawaited(_closeCheckout(id));
      if (!(_pending?.isCompleted ?? true)) _pending!.complete(id);
    }
  }
}
