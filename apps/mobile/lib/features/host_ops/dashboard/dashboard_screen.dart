import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/before_online_sheet.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_view.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/onboarding/permissions/permissions_view.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/data/account_avatar_image.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 24 Host Dashboard, the Dashboard tab root of the host shell.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  DashboardController get _ctrl => ref.read(dashboardControllerProvider.notifier);

  Future<void> _master(bool on) async {
    final before = ref.read(dashboardControllerProvider);
    final wasOffline = before is DashboardLoaded && !before.availability.online;
    final result = await _ctrl.setMaster(on);
    if (!mounted) return;
    final current = ref.read(dashboardControllerProvider);
    if (on &&
        wasOffline &&
        result == MasterResult.done &&
        current is DashboardLoaded &&
        current.availability.online &&
        current.availability.ownedByThisDevice &&
        !current.connectionUncertain &&
        isOnline(ref)) {
      // A single light platform haptic follows success, never a tap, retry or heartbeat.
      await HapticFeedback.lightImpact();
    }
    if (mounted && result == MasterResult.blocked) await _showBeforeOnline();
  }

  Future<void> _showBeforeOnline() async {
    await showDilkiSheet<void>(
      context,
      builder: (_) => Consumer(
        builder: (context, ref, _) {
          final s = ref.watch(dashboardControllerProvider);
          if (s is! DashboardLoaded) return const SizedBox.shrink();
          final languages = s.availability.requirements.languages;
          final l = AppLocalizations.of(context);
          return BeforeOnlineSheet(
            rows: [
              BeforeOnlineRow(
                item: BeforeOnlineItem.permissions,
                done: s.permissionsDone,
                detail: s.permissionsDone || s.granted.length == AppPermission.values.length
                    ? null
                    : [
                        for (final permission in AppPermission.values)
                          if (!s.granted.contains(permission))
                            switch (permission) {
                              AppPermission.camera => l.permissionsCamera,
                              AppPermission.microphone => l.permissionsMicrophone,
                              AppPermission.notifications => l.permissionsNotifications,
                            },
                      ].join(', '),
              ),
              BeforeOnlineRow(
                item: BeforeOnlineItem.languages,
                done:
                    languages.isNotEmpty &&
                    s.availability.requirements.languagesConfirmed &&
                    !s.missingRequirements.contains('LANGUAGES'),
                detail: languages.isEmpty ? null : languages.join(', '),
              ),
              BeforeOnlineRow(
                item: BeforeOnlineItem.terms,
                done: s.availability.requirements.termsAccepted && !s.missingRequirements.contains('TERMS'),
              ),
            ],
            onFix: (item) => unawaited(_fix(context, item)),
          );
        },
      ),
    );
    if (mounted) unawaited(_ctrl.refresh());
  }

  Future<void> _fix(BuildContext sheetContext, BeforeOnlineItem item) async {
    switch (item) {
      case BeforeOnlineItem.permissions:
        final blocked = await _ctrl.requestPermissions();
        if (!mounted || blocked == null || !sheetContext.mounted) return;
        await showDilkiDialog<void>(
          sheetContext,
          barrierDismissible: false,
          builder: (ctx) => PermissionOffDialog(
            permission: blocked,
            onOpenSettings: () {
              Navigator.of(ctx).pop();
              unawaited(_ctrl.openSettings());
            },
            onNotNow: () => Navigator.of(ctx).pop(),
          ),
        );
      case BeforeOnlineItem.languages:
        await sheetContext.pushScreen<void>('09A', params: {'as': 'sheet'});
        if (mounted) await _ctrl.refresh();
      case BeforeOnlineItem.terms:
        await sheetContext.pushScreen<void>('11A');
        if (mounted) await _ctrl.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(dashboardControllerProvider);
    final shell = ref.watch(shellControllerProvider);
    final summary = shell is ShellLoaded ? shell.summary : null;
    final nickname = summary?.nickname;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AppShell(
        tab: ShellTab.hostDashboard,
        dashboardStyle: true,
        child: Builder(
          builder: (context) => DashboardView(
            state: s,
            name: nickname == null || nickname.isEmpty ? null : nickname,
            avatar: accountAvatarImage(ref, summary?.avatarUrl),
            initial: nickname == null || nickname.isEmpty ? null : nickname.characters.first.toUpperCase(),
            deviceOnline: isOnline(ref),
            onAvatar: () => AppShell.openDrawer(context),
            onMaster: (on) => unawaited(_master(on)),
            onChannel: (channel, on) => unawaited(_ctrl.setChannel(channel, on)),
            onRetry: () => unawaited(_ctrl.load()),
            date: ref.watch(clockProvider)().toUtc().add(const Duration(hours: 5, minutes: 30)),
          ),
        ),
      ),
    );
  }
}
