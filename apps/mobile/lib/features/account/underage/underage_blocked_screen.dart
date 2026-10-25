import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/account/restore/account_actions.dart';
import 'package:frndu_mobile/features/account/underage/underage_blocked_view.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';

/// 06.1 Under-18 Blocked (session status `UNDERAGE_BLOCKED`): not dismissible, no back.
/// Read our policy opens 68, Contact Support the age verification help page from
/// `GET /config` (hidden without one), Log Out signs out to 01.
class UnderageBlockedScreen extends ConsumerWidget {
  const UnderageBlockedScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final help = configLink(ref, 'age_verification');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: false,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: UnderageBlockedView(
            message: l.underageMessage,
            // The Terms of Service carry the 18+ rule (68 Default).
            onReadPolicy: () => unawaited(context.pushScreen('68', params: {'reason': 'Default'})),
            onContactSupport: help == null ? null : () => unawaited(openExternalLink(help)),
            onLogOut: () => unawaited(signOutToWelcome(context, ref)),
          ),
        ),
      ),
    );
  }
}
