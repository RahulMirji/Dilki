import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/features/host_ops/leaderboard/leaderboard_controller.dart';
import 'package:frndu_mobile/features/host_ops/leaderboard/leaderboard_view.dart';
import 'package:frndu_mobile/features/shell/app_shell.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';

/// 69 Host Leaderboard, the Leaderboard tab root of the host shell.
class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  LeaderboardController get _ctrl => ref.read(leaderboardControllerProvider.notifier);

  static ImageProvider? _image(String? url) => url == null ? null : NetworkImage(url);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AppShell(
        tab: ShellTab.hostLeaderboard,
        child: LeaderboardView(
          state: ref.watch(leaderboardControllerProvider),
          image: _image,
          onRetry: () => unawaited(_ctrl.load()),
          onRefresh: _ctrl.refresh,
        ),
      ),
    );
  }
}
