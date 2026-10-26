import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/system/external_links.dart';
import 'package:frndu_mobile/features/wallet/payment_result/payment_result_controller.dart';
import 'package:frndu_mobile/features/wallet/payment_result/payment_result_view.dart';
import 'package:go_router/go_router.dart';

class PaymentResultScreen extends ConsumerWidget {
  const PaymentResultScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderId = params['order'];
    if (orderId == null || orderId.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.goScreen('13');
      });
      return const SizedBox.shrink();
    }

    final state = ref.watch(paymentResultControllerProvider(orderId));
    final support = ref.watch(remoteConfigProvider).value?.links['support'];

    void onContinue() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.goScreen('13');
      }
    }

    final Widget body = switch (state) {
      PaymentResultInitial() => const SizedBox.shrink(),
      PaymentResultError() => const SizedBox.shrink(),
      PaymentResultLoaded(:final order, :final isChecking) => PaymentResultView(
        order: order,
        isChecking: isChecking,
        supportUrl: support,
        onContinue: onContinue,
        onViewReceipt: () => context.pushScreen('31', params: {'tab': 'purchases'}),
        onCheckStatus: () => ref.read(paymentResultControllerProvider(orderId).notifier).checkStatus(),
        onBackToApp: onContinue,
        onTryAgain: () => context.pop('retry'),
        onChooseAnotherBundle: () => context.goScreen('30'),
        onContactSupport: support == null ? null : () => unawaited(openExternalLink(support)),
      ),
    };

    return PopScope(
      canPop: false,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(resizeToAvoidBottomInset: false, body: body),
      ),
    );
  }
}
