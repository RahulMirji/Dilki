import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/features/onboarding/gender/gender_controller.dart';
import 'package:dilki_mobile/features/onboarding/gender/gender_view.dart';
import 'package:dilki_mobile/features/onboarding/gender/top_notice.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 04 Gender.
class GenderScreen extends ConsumerWidget {
  const GenderScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  Future<void> _continue(BuildContext context, WidgetRef ref) async {
    final ctrl = ref.read(genderControllerProvider.notifier);
    final s = ref.read(genderControllerProvider);
    final SessionInfo? session;
    if (s.locked) {
      session = await ctrl.resume();
    } else {
      final gender = s.selected;
      if (gender == null) return;
      final confirmed = await showDilkiDialog<bool>(
        context,
        barrierDismissible: false,
        builder: (dialogContext) => GenderConfirmDialog(
          gender: gender,
          onConfirm: () => Navigator.of(dialogContext).pop(true),
          onGoBack: () => Navigator.of(dialogContext).pop(false),
        ),
      );
      if (confirmed != true) return;
      session = await ctrl.save();
    }
    if (session != null && context.mounted) goToSession(context, ref, session);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(genderControllerProvider);
    final online = isOnline(ref);
    final button = s.busy
        ? ButtonUi.loading
        : online && s.canContinue
        ? ButtonUi.enabled
        : ButtonUi.disabled;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: GenderView(
          selected: s.selected,
          failure: s.failure,
          locked: s.locked,
          notice: !online
              ? TopNotice.offline
              : s.failed
              ? TopNotice.error
              : null,
          button: button,
          onSelect: ref.read(genderControllerProvider.notifier).select,
          onContinue: () => _continue(context, ref),
        ),
      ),
    );
  }
}
