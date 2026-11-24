import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/onboarding/gender/top_notice.dart';
import 'package:dilki_mobile/features/verification/method/method_controller.dart';
import 'package:dilki_mobile/features/verification/method/method_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 07 Verification Method. Back returns to the host profile (06); Proceed opens 08.
class MethodScreen extends ConsumerWidget {
  const MethodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(methodControllerProvider, (_, next) {
      if (next is MethodRedirect) context.goScreen(next.screenId);
    });
    final s = ref.watch(methodControllerProvider);
    final online = isOnline(ref);
    final ctrl = ref.read(methodControllerProvider.notifier);
    final (loading, selected, failed) = switch (s) {
      MethodReady(:final selected, :final failed) => (false, selected, failed),
      MethodLoading() || MethodRedirect() => (true, false, false),
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: MethodView(
          loading: loading,
          selected: selected,
          notice: !online
              ? TopNotice.offline
              : failed
              ? TopNotice.error
              : null,
          canProceed: online && !loading && selected,
          onBack: () => context.canPop() ? context.pop() : context.goScreen('09A'),
          onSelect: ctrl.select,
          onProceed: () => context.pushScreen<void>('08'),
        ),
      ),
    );
  }
}
