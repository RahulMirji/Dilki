import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/system/external_links.dart';
import 'package:dilki_mobile/features/wallet/payment_result/data/payment_order_repository.dart';
import 'package:dilki_mobile/features/wallet/payment_result/payment_result_controller.dart';
import 'package:dilki_mobile/features/wallet/payment_result/payment_result_view.dart';
import 'package:dilki_mobile/features/wallet/payment_result/widgets/payment_celebration.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/center_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final _celebratedPaymentsProvider = Provider<Set<String>>((ref) {
  ref.watch(chatAccountProvider);
  return <String>{};
});

class PaymentResultScreen extends ConsumerStatefulWidget {
  const PaymentResultScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<PaymentResultScreen> createState() => _PaymentResultScreenState();
}

class _PaymentResultScreenState extends ConsumerState<PaymentResultScreen> {
  bool _celebrationScheduled = false;
  bool _celebrationOpen = false;
  Timer? _successClose;
  Map<String, String> get params => widget.params;

  @override
  void dispose() {
    _successClose?.cancel();
    super.dispose();
  }

  void _leave({String fallback = '13'}) {
    _successClose?.cancel();
    _successClose = null;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        context.goScreen(fallback);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _closeSuccessfulResult() {
    if (widget.params['receipt'] == '1' || !mounted || _celebrationOpen || ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    _successClose ??= Timer(const Duration(milliseconds: 500), () {
      _successClose = null;
      if (mounted && !_celebrationOpen && ModalRoute.of(context)?.isCurrent != false) {
        _leave(fallback: '30');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final orderId = params['order'];
    if (orderId == null || orderId.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.goScreen('13');
      });
      return const SizedBox.shrink();
    }

    final state = ref.watch(paymentResultControllerProvider(orderId));
    final support = ref.watch(remoteConfigProvider).value?.links['support'];
    if (params['celebrate'] == '1' &&
        !_celebrationScheduled &&
        state is PaymentResultLoaded &&
        state.order.status == PaymentOrderStatus.succeeded) {
      final seen = ref.read(_celebratedPaymentsProvider);
      if (seen.add(orderId)) {
        _celebrationScheduled = true;
        _celebrationOpen = true;
        final order = state.order;
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          try {
            if (mounted && ModalRoute.of(context)?.isCurrent != false) await showPaymentCelebration(context, order);
          } finally {
            _celebrationOpen = false;
            _closeSuccessfulResult();
          }
        });
      }
    }
    if (state is PaymentResultLoaded && state.order.status == PaymentOrderStatus.succeeded) {
      _closeSuccessfulResult();
    } else {
      _successClose?.cancel();
      _successClose = null;
    }

    void onContinue() => _leave(
      fallback: state is PaymentResultLoaded && state.order.status == PaymentOrderStatus.succeeded ? '30' : '13',
    );

    final Widget body = switch (state) {
      PaymentResultInitial() => DilkiBackground(
        child: Center(
          child: Semantics(
            label: AppLocalizations.of(context).paymentLoading,
            liveRegion: true,
            child: const DilkiSpinner(color: AppColors.blue),
          ),
        ),
      ),
      PaymentResultError() => DilkiBackground(
        child: CenterState(
          glyph: LucideGlyph.cloudOff,
          title: AppLocalizations.of(context).paymentLoadErrorTitle,
          body: AppLocalizations.of(context).paymentLoadErrorBody,
          actions: [
            DilkiButton(
              label: AppLocalizations.of(context).paymentTryAgain,
              onPressed: () => ref.read(paymentResultControllerProvider(orderId).notifier).retry(),
            ),
            LinkRow(label: AppLocalizations.of(context).paymentBackToApp, onTap: onContinue),
          ],
        ),
      ),
      PaymentResultLoaded(:final order, :final isChecking) => PaymentResultView(
        order: order,
        isChecking: isChecking,
        supportUrl: support,
        onContinue: onContinue,
        onViewReceipt: () => context.pushScreen('31', params: {'tab': 'purchases'}),
        onCheckStatus: () => ref.read(paymentResultControllerProvider(orderId).notifier).checkStatus(),
        onBackToApp: onContinue,
        onTryAgain: () {
          if (context.canPop()) {
            context.pop('retry');
          } else {
            context.goScreen('30');
          }
        },
        onChooseAnotherBundle: () => context.goScreen('30'),
        onContactSupport: support == null ? null : () => unawaited(openExternalLink(support)),
      ),
    };

    return PopScope(
      canPop: Navigator.of(context).canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onContinue();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(resizeToAvoidBottomInset: false, body: body),
      ),
    );
  }
}
