import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

/// The runtime permissions 12 asks for, in the order it asks for them.
enum AppPermission { camera, microphone, notifications }

/// What the system says about a permission.
enum PermissionAnswer {
  granted,

  /// Not granted; asking again shows the system prompt (or the user cannot change it).
  denied,

  /// Permanently denied: the system will not prompt again, only its settings can change it.
  blocked,
}

/// The device's permission prompts, behind an interface so tests can fake them.
abstract interface class DevicePermissions {
  /// The current answer, without a prompt.
  Future<PermissionAnswer> status(AppPermission permission);

  /// Shows the system prompt when the system still allows one, answers at once otherwise.
  Future<PermissionAnswer> request(AppPermission permission);

  /// Opens the app's page in the system settings and completes when the user is back.
  Future<void> openSettings();
}

/// [DevicePermissions] on `permission_handler`.
class SystemPermissions implements DevicePermissions {
  const SystemPermissions();

  static Permission _of(AppPermission p) => switch (p) {
    AppPermission.camera => Permission.camera,
    AppPermission.microphone => Permission.microphone,
    AppPermission.notifications => Permission.notification,
  };

  static PermissionAnswer _answer(PermissionStatus s) => switch (s) {
    PermissionStatus.granted || PermissionStatus.limited || PermissionStatus.provisional => PermissionAnswer.granted,
    // Android reports this only as the result of a request; iOS after any denial.
    PermissionStatus.permanentlyDenied => PermissionAnswer.blocked,
    // Restricted (iOS parental controls) cannot be changed by the user, not even in Settings.
    PermissionStatus.denied || PermissionStatus.restricted => PermissionAnswer.denied,
  };

  @override
  Future<PermissionAnswer> status(AppPermission permission) async => _answer(await _of(permission).status);

  @override
  Future<PermissionAnswer> request(AppPermission permission) async => _answer(await _of(permission).request());

  @override
  Future<void> openSettings() async {
    final back = Completer<void>();
    final listener = AppLifecycleListener(
      onResume: () {
        if (!back.isCompleted) back.complete();
      },
    );
    try {
      if (await openAppSettings()) await back.future;
    } finally {
      listener.dispose();
    }
  }
}

final devicePermissionsProvider = Provider<DevicePermissions>((ref) => const SystemPermissions());
