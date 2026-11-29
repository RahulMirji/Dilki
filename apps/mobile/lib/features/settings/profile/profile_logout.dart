import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_view.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared confirmation for the user and host Profile tabs.
Future<void> confirmProfileLogout(BuildContext context, WidgetRef ref) async {
  final loggingOut = ValueNotifier<bool>(false);
  var open = true;
  try {
    await showDilkiDialog<void>(
      context,
      barrierDismissible: false,
      builder: (ctx) => ValueListenableBuilder<bool>(
        valueListenable: loggingOut,
        builder: (ctx, busy, _) => PopScope(
          canPop: !busy,
          child: SettingsLogOutDialog(
            busy: busy,
            onCancel: () {
              if (!loggingOut.value) Navigator.of(ctx).pop();
            },
            onConfirm: () async {
              if (loggingOut.value) return;
              loggingOut.value = true;
              try {
                // Local sign-out first; the router guard then opens 01 and drops this dialog.
                await ref.read(signOutProvider)();
                if (ctx.mounted && ModalRoute.of(ctx)?.isCurrent == true) Navigator.of(ctx).pop();
              } finally {
                if (open) loggingOut.value = false;
              }
            },
          ),
        ),
      ),
    );
  } finally {
    open = false;
    loggingOut.dispose();
  }
}
