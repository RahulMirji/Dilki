import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/account/restore/account_actions.dart';
import 'package:dilki_mobile/features/account/restore/account_restore_controller.dart';
import 'package:dilki_mobile/features/account/restore/account_restore_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 03A Account Restore: shown while the account is in its deletion grace period. No back:
/// the user restores the account (next session: 13, or 24 for a host) or keeps the deletion
/// and is signed out (01).
class AccountRestoreScreen extends ConsumerStatefulWidget {
  const AccountRestoreScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  ConsumerState<AccountRestoreScreen> createState() => _AccountRestoreScreenState();
}

class _AccountRestoreScreenState extends ConsumerState<AccountRestoreScreen> {
  AccountRestoreController get _ctrl => ref.read(accountRestoreControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    unawaited(Future.microtask(_ctrl.load));
  }

  Future<void> _restore(bool online) async {
    final session = await _ctrl.restore(online: online);
    if (session != null && mounted) goToSession(context, ref, session);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(accountRestoreControllerProvider);
    final online = isOnline(ref);
    // Details that failed to load are fetched again once the connection is back.
    ref.listen(onlineProvider, (previous, next) {
      final now = ref.read(accountRestoreControllerProvider);
      if (previous?.value == false && next.value == true && now.deletion == null && !now.loading) {
        unawaited(_ctrl.load());
      }
    });
    final support = configLink(ref, 'support');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: false,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: AccountRestoreView(
            deletion: s.deletion,
            loading: s.loading,
            failure: s.failure,
            online: online,
            onRetry: _ctrl.load,
            banner: !online ? RestoreBanner.offline : (s.failed ? RestoreBanner.error : null),
            limitReached: s.limitReached,
            adminOnly: s.adminOnly,
            restoring: s.restoring,
            onRestore: _ctrl.canRestore(online: online) ? () => unawaited(_restore(online)) : null,
            onContinueDeletion: () {
              if (!s.restoring) unawaited(signOutToWelcome(context, ref));
            },
            onContactSupport: support == null ? null : () => unawaited(openExternalLink(support)),
          ),
        ),
      ),
    );
  }
}
