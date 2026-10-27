import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/wallet/payment_result/data/payment_order_repository.dart';

sealed class PaymentResultState {
  const PaymentResultState();
}

class PaymentResultInitial extends PaymentResultState {
  const PaymentResultInitial();
}

class PaymentResultLoaded extends PaymentResultState {
  const PaymentResultLoaded({required this.order, this.isChecking = false});

  final PaymentOrder order;
  final bool isChecking;

  PaymentResultLoaded copyWith({PaymentOrder? order, bool? isChecking}) {
    return PaymentResultLoaded(order: order ?? this.order, isChecking: isChecking ?? this.isChecking);
  }
}

class PaymentResultError extends PaymentResultState {
  const PaymentResultError(this.failure);

  final AppFailure failure;
}

class PaymentResultController extends Notifier<PaymentResultState> {
  PaymentResultController(this.orderId);

  final String orderId;

  static const pollInterval = Duration(seconds: 5);
  static const maxPollDuration = Duration(minutes: 2);

  Timer? _pollTimer;
  DateTime? _pollStartTime;

  @override
  PaymentResultState build() {
    ref.onDispose(() {
      _pollTimer?.cancel();
    });
    unawaited(Future.microtask(load));
    return const PaymentResultInitial();
  }

  Future<void> load() async {
    try {
      final order = await ref.read(paymentOrderRepositoryProvider).getOrder(orderId);
      if (!ref.mounted) return;
      state = PaymentResultLoaded(order: order);
      _handlePolling(order.status);
    } on Object catch (e) {
      if (!ref.mounted) return;
      state = PaymentResultError(AppFailure.from(e));
    }
  }

  Future<void> retry() async {
    if (state is! PaymentResultError) return;
    state = const PaymentResultInitial();
    await load();
  }

  Future<void> checkStatus() async {
    final current = state;
    if (current is! PaymentResultLoaded || current.isChecking) return;
    state = current.copyWith(isChecking: true);
    try {
      final order = await ref.read(paymentOrderRepositoryProvider).getOrder(orderId);
      if (!ref.mounted) return;
      state = PaymentResultLoaded(order: order, isChecking: false);
      _handlePolling(order.status);
    } on Object catch (_) {
      if (!ref.mounted) return;
      state = current.copyWith(isChecking: false);
    }
  }

  void _handlePolling(PaymentOrderStatus status) {
    _pollTimer?.cancel();
    if (status != PaymentOrderStatus.pending) return;

    _pollStartTime ??= DateTime.now();
    if (DateTime.now().difference(_pollStartTime!) >= maxPollDuration) {
      return;
    }

    _pollTimer = Timer(pollInterval, () {
      if (!ref.mounted) return;
      unawaited(_pollTick());
    });
  }

  Future<void> _pollTick() async {
    try {
      final order = await ref.read(paymentOrderRepositoryProvider).getOrder(orderId);
      if (!ref.mounted) return;
      state = PaymentResultLoaded(order: order, isChecking: false);
      _handlePolling(order.status);
    } on Object catch (_) {
      if (!ref.mounted) return;
      _handlePolling(PaymentOrderStatus.pending);
    }
  }
}

final paymentResultControllerProvider = NotifierProvider.autoDispose
    .family<PaymentResultController, PaymentResultState, String>(PaymentResultController.new);
