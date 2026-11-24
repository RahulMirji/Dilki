import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/settings/notifications/notification_prefs_controller.dart';
import 'package:dilki_mobile/features/settings/notifications/notification_prefs_view.dart';
import 'package:dilki_mobile/features/settings/notifications/quiet_hours_sheet.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 60 Notification Preferences, pushed from 40. Every change is saved at once; a failed save
/// puts the switch back and shows the toast. The OS permission is checked on open and whenever
/// the app comes back (the user may have changed it in the system settings).
class NotificationPrefsScreen extends ConsumerStatefulWidget {
  const NotificationPrefsScreen({super.key});

  @override
  ConsumerState<NotificationPrefsScreen> createState() => _NotificationPrefsScreenState();
}

class _NotificationPrefsScreenState extends ConsumerState<NotificationPrefsScreen> {
  late final AppLifecycleListener _lifecycle;
  var _osOff = false;
  String? _toast;
  Timer? _toastTimer;

  NotifPrefsController get _ctrl => ref.read(notifPrefsControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_checkPermission()));
    unawaited(_checkPermission());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _toastTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    try {
      final answer = await ref.read(devicePermissionsProvider).status(AppPermission.notifications);
      if (mounted) setState(() => _osOff = answer != PermissionAnswer.granted);
    } on Object {
      // The plugin is unavailable (tests, unsupported platform): no banner.
    }
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    setState(() => _toast = message);
    _toastTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  void _result(bool? ok) {
    if (ok == false && mounted) _showToast(AppLocalizations.of(context).notifPrefsSaveFailed);
  }

  Future<void> _quietHours() async {
    final s = ref.read(notifPrefsControllerProvider);
    if (s is! NotifPrefsLoaded) return;
    await showDilkiSheet<void>(
      context,
      builder: (_) => QuietHoursSheet(initial: s.prefs.quietHours, onSave: _ctrl.setQuietHours),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: NotificationPrefsView(
          state: ref.watch(notifPrefsControllerProvider),
          osNotificationsOff: _osOff,
          online: isOnline(ref),
          toast: _toast,
          onBack: () => context.canPop() ? context.pop() : context.goScreen('40'),
          onOpenSettings: () =>
              unawaited(ref.read(devicePermissionsProvider).openSettings().then((_) => _checkPermission())),
          onToggle: (key, on) => unawaited(_ctrl.setCategory(key, on).then(_result)),
          onFrequency: (f) => unawaited(_ctrl.setFrequency(f).then(_result)),
          onQuietHours: () => unawaited(_quietHours()),
          onRetry: () => unawaited(_ctrl.load()),
        ),
      ),
    );
  }
}
