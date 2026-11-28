import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_status_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/status/host_status_controller.dart';
import 'package:dilki_mobile/features/host_onboarding/status/host_status_views.dart';
import 'package:dilki_mobile/features/system/external_links.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 10 Verification Pending and 11 Verification Result, one route each: both follow
/// `GET /host/verification/status`, so a decision on 10 moves to 11 and a pending
/// status on 11 moves back to 10. No back on either (the review is in progress or done).
class HostStatusScreen extends ConsumerStatefulWidget {
  const HostStatusScreen({super.key, required this.id});

  /// `10` or `11`.
  final String id;

  @override
  ConsumerState<HostStatusScreen> createState() => _HostStatusScreenState();
}

class _HostStatusScreenState extends ConsumerState<HostStatusScreen> with WidgetsBindingObserver {
  bool _signingOut = false;

  Future<void> _signOut() async {
    if (_signingOut) return;
    _signingOut = true;
    try {
      final l = AppLocalizations.of(context);
      final confirmed = await showDilkiDialog<bool>(
        context,
        builder: (dialogContext) => DilkiDialog(
          title: l.settingsLogOutTitle,
          body: l.settingsLogOutBody,
          actions: [
            DilkiButton(label: l.settingsLogOut, onPressed: () => Navigator.of(dialogContext).pop(true)),
            DilkiButton(
              label: l.settingsCancel,
              kind: DilkiButtonKind.ghost,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
          ],
        ),
      );
      if (confirmed == true && mounted) await ref.read(signOutProvider)();
    } finally {
      _signingOut = false;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual(hostStatusControllerProvider, (_, next) {
      if (next == null) return;
      if (next is VerificationUnavailable) return;
      if (next is VerificationNotSubmitted) {
        context.goScreen('07');
        return;
      }
      final target = next is VerificationPending ? '10' : '11';
      if (target != widget.id) context.goScreen(target);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      ref.read(hostStatusControllerProvider.notifier).setActive(state == AppLifecycleState.resumed);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(hostStatusControllerProvider);
    final support = ref.watch(remoteConfigProvider).value?.links['support'];
    final Widget body = switch (status) {
      null || VerificationNotSubmitted() => const Center(child: CircularProgressIndicator()),
      VerificationUnavailable() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(AppLocalizations.of(context).genericError),
            DilkiButton(
              label: AppLocalizations.of(context).systemRetry,
              onPressed: () => unawaited(ref.read(hostStatusControllerProvider.notifier).refresh()),
            ),
          ],
        ),
      ),
      VerificationPending(:final takingLonger) => PendingView(
        takingLonger: takingLonger,
        offline: !isOnline(ref),
        onSignOut: () => unawaited(_signOut()),
      ),
      VerificationApproved() => ApprovedView(
        onLaunch: () => context.goScreen(isApprovedHostOrNull(ref.read(sessionProvider)) ? '24' : '11A'),
      ),
      VerificationRejected(:final reason, :final canReapply, :final retryAt) => RejectedView(
        reason: reason,
        retryAt: retryAt,
        onReapply: canReapply ? () => context.goScreen('07') : null,
        onContactSupport: support == null ? null : () => unawaited(openExternalLink(support)),
      ),
      VerificationRejectedPermanently(:final reason) => RejectedView(
        reason: reason,
        permanent: true,
        onReapply: null,
        onContactSupport: support == null ? null : () => unawaited(openExternalLink(support)),
      ),
    };
    return PopScope(
      canPop: false,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(resizeToAvoidBottomInset: false, body: body),
      ),
    );
  }
}
