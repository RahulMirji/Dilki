import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/onboarding/permissions/permissions_controller.dart';
import 'package:dilki_mobile/features/onboarding/permissions/permissions_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 12 Permissions Primer. No back: the system back gesture leaves the app as on any first
/// screen of the stack.
class PermissionsPrimerScreen extends ConsumerWidget {
  const PermissionsPrimerScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  PermissionsController _ctrl(WidgetRef ref) => ref.read(permissionsControllerProvider.notifier);

  Future<void> _grant(BuildContext context, WidgetRef ref) async {
    final session = await _ctrl(ref).grant(onBlocked: (permission) => _askOpenSettings(context, permission));
    if (session != null && context.mounted) goToSession(context, ref, session);
  }

  Future<void> _notNow(BuildContext context, WidgetRef ref) async {
    final session = await _ctrl(ref).notNow();
    if (session != null && context.mounted) goToSession(context, ref, session);
  }

  /// The Dialog-*-Off frame for [permission]; true when the user chose Open Settings.
  Future<bool> _askOpenSettings(BuildContext context, AppPermission permission) async {
    if (!context.mounted) return false;
    final open = await showDilkiDialog<bool>(
      context,
      barrierDismissible: false,
      builder: (dialogContext) => PermissionOffDialog(
        permission: permission,
        onOpenSettings: () => Navigator.of(dialogContext).pop(true),
        onNotNow: () => Navigator.of(dialogContext).pop(false),
      ),
    );
    return open == true;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(permissionsControllerProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: PermissionsView(
          sending: s.sending,
          message: s.failure == null
              ? null
              : FailureMessage.resolve(
                  l,
                  title: l.permissionsTitle,
                  failure: s.cause,
                  online: s.cause == null && s.failure == PermissionsFailure.offline ? false : null,
                ).body,
          onGrant: () => _grant(context, ref),
          onNotNow: () => _notNow(context, ref),
        ),
      ),
    );
  }
}
