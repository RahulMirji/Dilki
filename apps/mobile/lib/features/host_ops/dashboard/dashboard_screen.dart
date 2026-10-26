import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/host_ops/dashboard/before_online_sheet.dart';
import 'package:frndu_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:frndu_mobile/features/host_ops/dashboard/dashboard_view.dart';
import 'package:frndu_mobile/features/onboarding/permissions/permissions_view.dart';
import 'package:frndu_mobile/features/shell/app_shell.dart';
import 'package:frndu_mobile/features/shell/shell_controller.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';
import 'package:frndu_mobile/shared/widgets/dialogs/frndu_dialog.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';

/// 24 Host Dashboard, the Dashboard tab root of the host shell.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  DashboardController get _ctrl => ref.read(dashboardControllerProvider.notifier);

  Future<void> _master(bool on) async {
    final result = await _ctrl.setMaster(on);
    if (!mounted || result != MasterResult.blocked) return;
    await _showBeforeOnline();
  }

  Future<void> _showBeforeOnline() async {
    await showFrnduSheet<void>(
      context,
      builder: (_) => Consumer(
        builder: (context, ref, _) {
          final s = ref.watch(dashboardControllerProvider);
          if (s is! DashboardLoaded) return const SizedBox.shrink();
          final languages = s.availability.requirements.languages;
          return BeforeOnlineSheet(
            rows: [
              BeforeOnlineRow(item: BeforeOnlineItem.permissions, done: s.permissionsDone),
              BeforeOnlineRow(
                item: BeforeOnlineItem.languages,
                done: languages.isNotEmpty,
                detail: languages.isEmpty ? null : languages.join(', '),
              ),
              BeforeOnlineRow(item: BeforeOnlineItem.terms, done: s.availability.requirements.termsAccepted),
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
        await showFrnduDialog<void>(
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

  static ImageProvider? _image(String? url) => url == null ? null : NetworkImage(url);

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
        child: DashboardView(
          state: s,
          name: nickname == null || nickname.isEmpty ? null : nickname,
          avatar: _image(summary?.avatarUrl),
          initial: nickname == null || nickname.isEmpty ? null : nickname.characters.first.toUpperCase(),
          deviceOnline: isOnline(ref),
          onAvatar: () => AppShell.openDrawer(context),
          onMaster: (on) => unawaited(_master(on)),
          onChannel: (channel, on) => unawaited(_ctrl.setChannel(channel, on)),
          onRetry: () => unawaited(_ctrl.load()),
          onHistory: () => context.goScreen('25'),
          onEarnings: () => unawaited(context.pushScreen<void>('32')),
          onProfile: () => unawaited(context.pushScreen<void>('26')),
        ),
      ),
    );
  }
}
