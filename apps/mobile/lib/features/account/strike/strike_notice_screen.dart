import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/account/strike/strike_notice_controller.dart';
import 'package:frndu_mobile/features/account/strike/strike_notice_view.dart';
import 'package:url_launcher/url_launcher.dart';

/// 57 Strike Notice: a pending strike or warning the user must acknowledge before going on.
/// No back; Community guidelines (68) is pushed on top, the appeal opens the support page.
class StrikeNoticeScreen extends ConsumerWidget {
  const StrikeNoticeScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  static Future<void> _openSupport(String link) async {
    final uri = Uri.tryParse(link);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      // No app can open the link; the screen stays as it is.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(strikeNoticeControllerProvider);
    ref.listen(strikeNoticeControllerProvider, (_, next) {
      if (next is StrikeCleared) goToSession(context, ref, next.session);
    });
    final ctrl = ref.read(strikeNoticeControllerProvider.notifier);
    final support = ref.watch(remoteConfigProvider).value?.links['support'];
    final thumbnailUrl = s is StrikeShown ? s.strike.thumbnailUrl : null;

    Future<void> acknowledge() async {
      final next = await ctrl.acknowledge();
      if (next != null && context.mounted) goToSession(context, ref, next);
    }

    return PopScope(
      canPop: false,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: StrikeNoticeView(
            state: s,
            thumbnail: thumbnailUrl == null ? null : NetworkImage(thumbnailUrl),
            onAcknowledge: () => unawaited(acknowledge()),
            onGuidelines: () => context.pushScreen('68', params: const {'type': 'community_guidelines'}),
            onAppeal: support == null ? null : () => unawaited(_openSupport(support)),
            onRetry: () => unawaited(ctrl.retry()),
          ),
        ),
      ),
    );
  }
}
