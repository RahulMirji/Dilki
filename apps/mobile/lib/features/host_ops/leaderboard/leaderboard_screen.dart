import 'dart:async';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';

import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_view.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/shared/data/host_photo_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 69 Host Leaderboard, the Leaderboard tab root of the host shell.
class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  LeaderboardController get _ctrl => ref.read(leaderboardControllerProvider.notifier);

  int _visibleRows = 20;
  ImageProvider? _image(String? url) => hostPhotoImage(ref, url);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AppShell(
        tab: ShellTab.hostLeaderboard,
        child: LeaderboardView(
          key: ValueKey(ref.watch(chatAccountProvider)),
          state: ref.watch(leaderboardControllerProvider),
          image: _image,
          onRetry: () => unawaited(_ctrl.load()),
          onRefresh: _ctrl.refresh,
          period: _ctrl.period,
          onPeriod: (period) {
            setState(() => _visibleRows = 20);
            unawaited(_ctrl.select(period));
          },
          onVisibility: (visible) => unawaited(_ctrl.setVisibility(visible)),
          visibleCount: _visibleRows,
          onMore: () => setState(() => _visibleRows += 20),
        ),
      ),
    );
  }
}
