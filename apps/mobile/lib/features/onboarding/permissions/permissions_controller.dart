import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/onboarding/permissions/data/permissions_api.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The two buttons of 12.
enum PermissionsChoice { grant, notNow }

/// Why reporting the answers to the server failed.
enum PermissionsFailure { offline, error }

class PermissionsState {
  const PermissionsState({this.asking = false, this.sending, this.failure, this.cause});

  /// The permissions are being read or asked for; the system prompts and the Dialog-*-Off
  /// dialogs show over the Default state.
  final bool asking;

  /// The answers are being sent after this choice (its button shows the spinner).
  final PermissionsChoice? sending;
  final PermissionsFailure? failure;
  final AppFailure? cause;

  bool get busy => asking || sending != null;
}

/// 12 Permissions Primer: Grant Permissions asks for camera, microphone and notifications in
/// turn, Not now asks for none; both then tell the server what is granted and go on with the
/// session it answers.
class PermissionsController extends Notifier<PermissionsState> {
  @override
  PermissionsState build() => const PermissionsState();

  DevicePermissions get _device => ref.read(devicePermissionsProvider);

  /// Grant Permissions. [onBlocked] runs for a permission the system will not prompt for
  /// again (the Dialog-*-Off frames) and returns true when the user chose Open Settings.
  /// Returns the next session, or null when the report failed.
  Future<SessionInfo?> grant({required Future<bool> Function(AppPermission permission) onBlocked}) async {
    if (state.busy) return null;
    state = const PermissionsState(asking: true);
    final granted = <AppPermission>{};
    for (final p in AppPermission.values) {
      var answer = await _device.request(p);
      if (answer == PermissionAnswer.blocked && await onBlocked(p)) {
        await _device.openSettings();
        answer = await _device.status(p);
      }
      if (!ref.mounted) return null;
      if (answer == PermissionAnswer.granted) granted.add(p);
    }
    return _send(PermissionsChoice.grant, granted);
  }

  /// Not now: no prompts; reports what is already granted.
  Future<SessionInfo?> notNow() async {
    if (state.busy) return null;
    state = const PermissionsState(asking: true);
    final granted = <AppPermission>{
      for (final p in AppPermission.values)
        if (await _device.status(p) == PermissionAnswer.granted) p,
    };
    if (!ref.mounted) return null;
    return _send(PermissionsChoice.notNow, granted);
  }

  Future<SessionInfo?> _send(PermissionsChoice choice, Set<AppPermission> granted) async {
    state = PermissionsState(sending: choice);
    try {
      final session = await ref.read(permissionsApiProvider).save(granted);
      if (ref.mounted) state = const PermissionsState();
      return session;
    } on CancelledFailure {
      if (ref.mounted) state = const PermissionsState();
    } on AppFailure catch (failure) {
      if (ref.mounted) {
        state = PermissionsState(
          failure: failure is NetworkFailure && !failure.timedOut
              ? PermissionsFailure.offline
              : PermissionsFailure.error,
          cause: failure,
        );
      }
    }
    return null;
  }
}

final permissionsControllerProvider = NotifierProvider.autoDispose<PermissionsController, PermissionsState>(
  PermissionsController.new,
);
