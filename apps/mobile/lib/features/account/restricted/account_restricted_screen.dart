import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/app_router.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/account/restricted/account_restricted_controller.dart';
import 'package:frndu_mobile/features/account/restricted/account_restricted_view.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// 56 Account Restricted: the gate of a SUSPENDED or BANNED account. No back; the only ways
/// out are Log Out, the Community Guidelines (68, pushed on top) and the support page.
/// When a suspension runs out, the session is read again and the user moves on.
class AccountRestrictedScreen extends ConsumerStatefulWidget {
  const AccountRestrictedScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  ConsumerState<AccountRestrictedScreen> createState() => _AccountRestrictedScreenState();
}

class _AccountRestrictedScreenState extends ConsumerState<AccountRestrictedScreen> {
  /// The countdown shows minutes at most, so twice a minute is enough.
  static const _tick = Duration(seconds: 30);
  Timer? _ticker;

  AccountRestrictedController get _ctrl => ref.read(accountRestrictedControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(_tick, (_) => _onTick());
    WidgetsBinding.instance.addPostFrameCallback((_) => _onTick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _onTick() {
    if (!mounted) return;
    setState(() {});
    final s = ref.read(accountRestrictedControllerProvider);
    final until = s is RestrictedReady ? s.restriction.suspendedUntil : null;
    if (until != null && !s.busy && !ref.read(clockProvider)().isBefore(until)) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final exit = await _ctrl.refresh();
    if (!mounted) return;
    switch (exit) {
      case RestrictionLifted(:final session):
        goToSession(context, ref, session);
      case RestrictedSignedOut():
        context.go(AppRoutes.splash);
      case null:
        break;
    }
  }

  Future<void> _logOut() async {
    await _ctrl.signOut();
    if (mounted) context.go(AppRoutes.splash);
  }

  Future<void> _openSupport(String link) async {
    final uri = Uri.tryParse(link);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      // No app can open the link; the screen stays as it is.
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(accountRestrictedControllerProvider);
    final support = ref.watch(remoteConfigProvider).value?.links['support'];
    return PopScope(
      canPop: false,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: AccountRestrictedView(
            state: s,
            now: ref.read(clockProvider)(),
            onSupport: support == null ? null : () => unawaited(_openSupport(support)),
            onGuidelines: () => context.pushScreen('68', params: const {'type': 'community_guidelines'}),
            onLogOut: () => unawaited(_logOut()),
            onRetry: () => unawaited(_refresh()),
          ),
        ),
      ),
    );
  }
}
