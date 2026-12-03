import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/features/onboarding/role/role_controller.dart';
import 'package:dilki_mobile/features/onboarding/role/role_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 05 Role Select. Back (the button and the system gesture) opens 04, which shows the saved
/// gender locked.
class RoleScreen extends ConsumerWidget {
  const RoleScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  Future<void> _continue(BuildContext context, WidgetRef ref) async {
    final session = await ref.read(roleControllerProvider.notifier).save();
    if (session != null && context.mounted) goToSession(context, ref, session);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(roleControllerProvider);
    final button = s.saving
        ? ButtonUi.loading
        : s.canContinue
        ? ButtonUi.enabled
        : ButtonUi.disabled;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.goScreen('04');
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: RoleView(
            selected: s.selected,
            failure: s.failure,
            failed: s.failed,
            button: button,
            onBack: () => context.goScreen('04'),
            onSelect: ref.read(roleControllerProvider.notifier).select,
            onContinue: () => _continue(context, ref),
          ),
        ),
      ),
    );
  }
}
