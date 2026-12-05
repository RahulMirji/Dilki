import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/safety/blocked/blocked_controller.dart';
import 'package:dilki_mobile/features/safety/blocked/blocked_view.dart';
import 'package:dilki_mobile/features/safety/data/blocks_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 41 Blocked Users. Unblock asks first (Unblock-Dialog), then shows a toast with the result.
/// A list that failed for lack of a connection loads again when the device is back online.
class BlockedScreen extends ConsumerStatefulWidget {
  const BlockedScreen({super.key});

  @override
  ConsumerState<BlockedScreen> createState() => _BlockedScreenState();
}

class _BlockedScreenState extends ConsumerState<BlockedScreen> {
  BlockedToast? _toast;
  Timer? _toastTimer;
  bool _dialogOpen = false;

  BlockedController get _ctrl => ref.read(blockedControllerProvider.notifier);

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  void _show(String message, LucideGlyph glyph) {
    _toastTimer?.cancel();
    setState(() => _toast = (message: message, glyph: glyph));
    _toastTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  Future<void> _confirm(BlockedUser user) async {
    if (_dialogOpen) return;
    _dialogOpen = true;
    final bool? confirmed;
    try {
      confirmed = await showDilkiDialog<bool>(
        context,
        builder: (ctx) => UnblockDialog(
          name: user.displayName,
          onConfirm: () => Navigator.of(ctx).pop(true),
          onCancel: () => Navigator.of(ctx).pop(false),
        ),
      );
    } finally {
      _dialogOpen = false;
    }
    if (!mounted || confirmed != true) return;
    final l = AppLocalizations.of(context);
    if (!isOnline(ref)) {
      _show(l.blockedFailedOffline(user.displayName), LucideGlyph.wifiOff);
      return;
    }
    final outcome = await _ctrl.unblock(user);
    if (!mounted) return;
    switch (outcome) {
      case UnblockOutcome.done:
        _show(l.blockedDone(user.displayName), LucideGlyph.checkCircle);
      case UnblockOutcome.offline:
        _show(l.blockedFailedOffline(user.displayName), LucideGlyph.wifiOff);
      case UnblockOutcome.failed:
        _show(l.blockedFailed(user.displayName), LucideGlyph.alertCircle);
      case UnblockOutcome.ignored:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<bool>>(onlineProvider, (previous, next) {
      final s = ref.read(blockedControllerProvider);
      if (next.value == true &&
          previous?.value == false &&
          ((s is BlockedFailed && s.offline) || (s is BlockedLoaded && s.failure is NetworkFailure))) {
        unawaited(_ctrl.load());
      }
    });
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: BlockedView(
          state: ref.watch(blockedControllerProvider),
          deviceOnline: isOnline(ref),
          toast: _toast,
          onBack: () => context.backOrScreen('40'),
          onNearEnd: () => unawaited(ref.read(blockedControllerProvider.notifier).loadMore()),
          onUnblock: (user) => unawaited(_confirm(user)),
          onRetry: () => unawaited(_ctrl.load()),
        ),
      ),
    );
  }
}
