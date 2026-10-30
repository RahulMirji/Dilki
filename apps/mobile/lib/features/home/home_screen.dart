import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/home/home_controller.dart';
import 'package:frndu_mobile/features/home/home_view.dart';
import 'package:frndu_mobile/features/match/quick_match/quick_match_screen.dart';
import 'package:frndu_mobile/features/shell/app_shell.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';
import 'package:intl/intl.dart';

/// 13 Home Feed, the Explore tab root of the user shell.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scroll = ScrollController();

  HomeController get _ctrl => ref.read(homeControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _ctrl.startPresenceUpdates();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static ImageProvider? _image(String? url) => url == null ? null : NetworkImage(url);

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(homeControllerProvider);
    final filters = ref.watch(feedFiltersProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final (summary, feed, notice) = switch (s) {
      HomeLoading() => (null, null, null),
      HomeFailed() => (null, null, HomeNotice.error),
      HomeLoaded() => (
        s.summary,
        HomeFeedUi(
          banners: s.summary.banners,
          categories: s.summary.categories,
          category: s.category,
          featured: s.featured,
          hosts: s.hosts,
          refreshing: s.refreshing,
          loadingMore: s.loadingMore,
        ),
        s.offline
            ? HomeNotice.offline
            : s.summary.verificationPending
            ? HomeNotice.guestPending
            : null,
      ),
    };
    final nickname = summary?.nickname;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AppShell(
        tab: ShellTab.explore,
        child: HomeView(
          initial: nickname == null || nickname.isEmpty ? null : nickname.characters.first.toUpperCase(),
          avatar: _image(summary?.avatarUrl),
          balance: summary == null ? null : NumberFormat.decimalPattern(locale).format(summary.balance),
          feed: feed,
          notice: notice,
          filterCount: filters.activeCount,
          image: _image,
          scrollController: _scroll,
          retrying: s is HomeFailed && s.refreshing,
          onAvatar: () => AppShell.openDrawer(context),
          onBalance: () => context.pushScreen<void>('30'),
          onSearch: () => context.pushScreen<void>('14'),
          onFilters: () => context.pushScreen<void>('14'),
          onBanner: (b) => context.pushScreen<void>(b.target, params: {if (b.hostId != null) 'id': b.hostId!}),
          onCategory: (c) => unawaited(_ctrl.selectCategory(c)),
          onHost: (h) => context.pushScreen<void>('16', params: {'id': h.id}),
          onQuickMatch: () => unawaited(showQuickMatch(context)),
          onRefresh: _ctrl.refresh,
          onNearEnd: () => unawaited(_ctrl.loadMore()),
        ),
      ),
    );
  }
}
