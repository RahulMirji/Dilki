import 'dart:async';

import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/shell/side_drawer_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/data/account_avatar_image.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 00 App Shell around a tab-root screen: `AppShell(tab: ShellTab.explore, child: HomeScreen())`.
///
/// Draws the floating bottom bar (badge from `GET /shell/summary`, hidden while the keyboard
/// is open) and owns the 00.1 side drawer: a tab root opens it with [AppShell.openDrawer]
/// (13 and 24 avatar) and a swipe from the left edge opens it too.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.tab,
    required this.child,
    this.overlay,
    this.dashboardStyle = false,
    this.confirmLeave,
    this.isTabRoot = true,
  });

  /// The tab drawn active.
  final ShellTab tab;

  /// False for a screen under [tab] that keeps the bar (25 Call History under Dashboard): a tap
  /// on [tab] then opens the tab's root instead of doing nothing.
  final bool isTabRoot;
  final Widget child;

  /// Uses the approved dashboard reference styling on the dashboard root only.
  final bool dashboardStyle;

  /// Asked before the shell leaves this tab root for another tab or a mode switch (`goScreen`
  /// replaces the page, so a `PopScope` inside the tab never hears about it). Null: leave at
  /// once. A tab with unsaved edits asks the user here and answers false to stay.
  final Future<bool> Function()? confirmLeave;

  /// See [AppShellView.overlay].
  final Widget? overlay;

  /// Opens the side drawer of the enclosing shell.
  static void openDrawer(BuildContext context) => context.findAncestorStateOfType<_AppShellState>()?.openDrawer();

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with SingleTickerProviderStateMixin {
  late final AnimationController _drawer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    reverseDuration: const Duration(milliseconds: 250),
  );
  Timer? _toastTimer;
  bool _idCopied = false;

  @override
  void dispose() {
    _toastTimer?.cancel();
    _drawer.dispose();
    super.dispose();
  }

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  void openDrawer() {
    unawaited(ref.read(shellControllerProvider.notifier).refresh());
    if (_reduceMotion) {
      _drawer.value = 1;
    } else {
      unawaited(_drawer.forward());
    }
  }

  Future<void> _closeDrawer() async {
    if (_reduceMotion) {
      _drawer.value = 0;
    } else {
      await _drawer.reverse();
    }
  }

  /// Runs [go] unless the tab root asks to stay (unsaved edits the user chose to keep editing).
  Future<void> _guarded(void Function() go) async {
    final ask = widget.confirmLeave;
    if (ask != null && !await ask()) return;
    if (mounted) go();
  }

  void _onTab(ShellTab tab) {
    if (tab == widget.tab && widget.isTabRoot) return;
    unawaited(_guarded(() => context.goScreen(tab.screenId)));
  }

  Future<void> _then(void Function() go) async {
    await _closeDrawer();
    if (mounted) go();
  }

  void _onEntry(DrawerEntry e) => unawaited(
    _then(
      () => e.switchesMode
          ? unawaited(_guarded(() => context.goScreen(e.screenId)))
          : unawaited(context.pushScreen<void>(e.screenId)),
    ),
  );

  Future<void> _onCopy(String id) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    unawaited(SemanticsService.sendAnnouncement(View.of(context), l.drawerIdCopied, Directionality.of(context)));
    _toastTimer?.cancel();
    setState(() => _idCopied = true);
    _toastTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _idCopied = false);
    });
  }

  Future<void> _onLogOut() async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDilkiDialog<bool>(
      context,
      builder: (ctx) => DilkiDialog(
        title: l.drawerLogOutTitle,
        body: l.drawerLogOutBody,
        actions: [
          DilkiButton(
            label: l.drawerLogOut,
            kind: DilkiButtonKind.destructive,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
          DilkiButton(
            label: l.drawerCancel,
            kind: DilkiButtonKind.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    // The router guard opens 01 once the session is gone.
    await ref.read(signOutProvider)();
  }

  void _onDragUpdate(DragUpdateDetails d) {
    final w = MediaQuery.sizeOf(context).width * 0.75;
    _drawer.value = (_drawer.value + d.primaryDelta! / w).clamp(0, 1);
  }

  void _onDragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v > 300 || (v > -300 && _drawer.value > 0.5)) {
      openDrawer();
    } else {
      unawaited(_closeDrawer());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shellControllerProvider);
    final summary = state is ShellLoaded ? state.summary : null;
    final version = ref.watch(appVersionProvider);
    final host = widget.tab.isHost;
    final base = Stack(
      fit: StackFit.expand,
      children: [
        AppShellView(
          tab: widget.tab,
          dashboardStyle: widget.dashboardStyle,
          unreadChats: summary?.unreadChats,
          onTab: _onTab,
          overlay: widget.overlay,
          child: widget.child,
        ),
        // Left-edge swipe opens the drawer.
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 16,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
          ),
        ),
      ],
    );
    return AnimatedBuilder(
      animation: _drawer,
      child: base,
      builder: (context, base) {
        final open = _drawer.value > 0;
        final url = summary?.avatarUrl;
        return PopScope(
          canPop: !open,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_closeDrawer());
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              base!,
              if (open)
                GestureDetector(
                  onHorizontalDragUpdate: _onDragUpdate,
                  onHorizontalDragEnd: _onDragEnd,
                  child: SideDrawerView(
                    state: state,
                    host: host,
                    progress: _drawer.value,
                    version: version,
                    avatarImage: accountAvatarImage(ref, url),
                    idCopied: _idCopied,
                    onEntry: _onEntry,
                    onProfile: () => _onEntry(DrawerEntry.profileSettings),
                    onPill: () => unawaited(_then(() => unawaited(context.pushScreen<void>(host ? '32' : '30')))),
                    onCopy: (id) => unawaited(_onCopy(id)),
                    onLogOut: () => unawaited(_onLogOut()),
                    onClose: () => unawaited(_closeDrawer()),
                    onRetry: () => unawaited(ref.read(shellControllerProvider.notifier).refresh()),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
