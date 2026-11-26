import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

/// The camera permission state used by avatar capture and video checks.
enum CameraAccess {
  granted,

  /// Refused this time; the system may ask again.
  denied,

  /// Refused for good (or restricted): only the system settings can turn it on.
  blocked,
}

/// The camera permission, behind an interface so tests do not need the plugin.
abstract interface class CameraPermission {
  Future<CameraAccess> status();

  /// Asks the system (shows its prompt when it still may).
  Future<CameraAccess> request();

  /// Opens this app's page in the system settings.
  Future<void> openSettings();
}

/// [CameraPermission] on `permission_handler`.
class PluginCameraPermission implements CameraPermission {
  const PluginCameraPermission();

  static CameraAccess _map(PermissionStatus s) => switch (s) {
    PermissionStatus.granted || PermissionStatus.limited => CameraAccess.granted,
    PermissionStatus.permanentlyDenied || PermissionStatus.restricted => CameraAccess.blocked,
    PermissionStatus.denied || PermissionStatus.provisional => CameraAccess.denied,
  };

  @override
  Future<CameraAccess> status() async => _map(await Permission.camera.status);

  @override
  Future<CameraAccess> request() async => _map(await Permission.camera.request());

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }
}

final cameraPermissionProvider = Provider<CameraPermission>((ref) => const PluginCameraPermission());
