import 'dart:async';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:uuid/uuid.dart';

/// SDK callbacks carry evidence only. The server owns capture and wallet fulfillment.
class RazorpayPurchases implements StorePurchases, PreparedStorePurchases, QuotedStorePurchases {
  RazorpayPurchases(this.dio, {this.expectedAccountId, DateTime Function()? now}) : _now = now ?? DateTime.now;
  final Dio dio;
  final String? expectedAccountId;
  final DateTime Function() _now;
  DateTime? _retryAfter;
  final Map<String, String> _attempts = {};
  Razorpay? _sdk;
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
      final data = Json.of(result.data);
      final order = data.obj('order');
      final id = order.str('id');
      _orderId = id;
      final checkout = data.objOrNull('checkout');
      if (order.str('status') == 'SUCCEEDED' || (order.str('status') == 'FAILED' && checkout == null)) {
        _attempts.remove(bundleId);
        return id;
      }
      if (checkout == null) return id;
      final sdk = _sdk ??= Razorpay();
      sdk.clear();
      sdk.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse response) {
        unawaited(_verified(id, response));
      });
      sdk.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse response) {
        // A dismissed/failed attempt can still be captured later; recover its server order.
        final busy =
            response.message == 'DILKI_CHECKOUT_RATE_LIMITED' ||
            response.message?.trim().toLowerCase() == 'too many requests';
        if (busy) {
          _retryAfter = _now().add(const Duration(minutes: 1));
          _attempts.remove(bundleId);
        }
        unawaited(_checkoutEnded(id, completion, providerBusy: busy));
      });
      sdk.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});
      sdk.open({
        ...checkout.raw,
        'retry': {'enabled': false},
        'timeout': 600,
      });
      final completed = await completion.future.timeout(
        const Duration(minutes: 10),
        onTimeout: () async {
          if (defaultTargetPlatform == TargetPlatform.android) {
            try {
              await const MethodChannel('in.dilki.mobile/checkout').invokeMethod<bool>('dismiss');
            } on Object {
              // Older app hosts may not support closing the native Checkout activity.
            }
          }
          await _closeCheckout(id);
          return id;
        },
      );
      _attempts.remove(bundleId);
      return completed;
    } finally {
      _pending = null;
      _orderId = null;
      _sdk?.clear();
    }
  }

  static const _providerBusy = ApiFailure(
    code: 'PAYMENT_PROVIDER_RATE_LIMITED',
    status: 429,
    retryAfter: Duration(minutes: 1),
  );

  Future<void> _checkoutEnded(String id, Completer<String> completion, {bool providerBusy = false}) async {
    await _closeCheckout(id);
    if (!completion.isCompleted) {
      if (providerBusy) {
        completion.completeError(_providerBusy);
      } else {
        completion.complete(id);
      }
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

  Future<void> _verified(String id, PaymentSuccessResponse response) async {
    try {
      if (response.paymentId != null && response.signature != null) {
        await dio.post<Object?>(
          '/wallet/orders/$id/verify',
          data: {'razorpay_payment_id': response.paymentId, 'razorpay_signature': response.signature},
          options: _options,
        );
      }
    } on Object {
      // The result screen and server reconciler recover a missing/late verification response.
    } finally {
      if (_orderId == id && !(_pending?.isCompleted ?? true)) _pending!.complete(id);
    }
  }

  void dispose() {
    _closed = true;
    final id = _orderId;
    if (id != null && !(_pending?.isCompleted ?? true)) _pending!.complete(id);
    _sdk?.clear();
  }
}
