import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/host_onboarding/data/host_status_repository.dart';
import 'package:frndu_mobile/features/host_onboarding/status/host_status_controller.dart';
import 'package:frndu_mobile/features/host_onboarding/status/host_status_views.dart';
import 'package:frndu_mobile/features/system/external_links.dart';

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

class _HostStatusScreenState extends ConsumerState<HostStatusScreen> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(hostStatusControllerProvider, (_, next) {
      if (next == null) return;
      final target = next is VerificationPending ? '10' : '11';
      if (target != widget.id) context.goScreen(target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(hostStatusControllerProvider);
    final support = ref.watch(remoteConfigProvider).value?.links['support'];
    final Widget body = switch (status) {
      null => const SizedBox.shrink(),
      VerificationPending(:final takingLonger) => PendingView(
        takingLonger: takingLonger,
        offline: !isOnline(ref),
        onExplore: () => context.goScreen('13'),
      ),
      VerificationApproved(:final tutorialDone) => ApprovedView(
        onLaunch: () => context.goScreen(tutorialDone ? '24' : '11A'),
      ),
      VerificationRejected(:final reason) => RejectedView(
        reason: reason,
        onReapply: () => context.goScreen('07'),
        onContactSupport: support == null ? null : () => unawaited(openExternalLink(support)),
      ),
      VerificationRejectedPermanently() => RejectedView(
        reason: null,
        onReapply: () {},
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
