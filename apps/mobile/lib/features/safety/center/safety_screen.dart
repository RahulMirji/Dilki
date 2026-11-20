import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/safety/center/safety_controller.dart';
import 'package:dilki_mobile/features/safety/center/safety_view.dart';
import 'package:dilki_mobile/features/safety/data/safety_repository.dart';
import 'package:dilki_mobile/features/system/external_links.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Opens a `tel:` or web link outside the app; replaced in tests.
final safetyLinkLauncherProvider = Provider<Future<void> Function(String link)>((ref) => openExternalLink);

/// 59 Safety Center. The helplines come from `GET /safety` and dial through a `tel:` link; the
/// support page behind "Report to Dilki" is the `support` link of `GET /config`. Helplines that
/// failed for lack of a connection load again when the device is back online.
class SafetyScreen extends ConsumerStatefulWidget {
  const SafetyScreen({super.key});

  @override
  ConsumerState<SafetyScreen> createState() => _SafetyScreenState();
}

class _SafetyScreenState extends ConsumerState<SafetyScreen> {
  bool _dialogOpen = false;

  SafetyController get _ctrl => ref.read(safetyControllerProvider.notifier);

  void _open(String link) => unawaited(ref.read(safetyLinkLauncherProvider)(link));

  Future<void> _emergency() async {
    if (_dialogOpen) return;
    _dialogOpen = true;
    try {
      final s = ref.read(safetyControllerProvider);
      final emergency = s is SafetyLoaded ? s.resources.emergency : null;
      final support = ref.read(remoteConfigProvider).value?.links['support'];
      final link = await showDilkiDialog<String>(
        context,
        builder: (ctx) => EmergencyDialog(
          emergency: emergency,
          onCall: () => Navigator.of(ctx).pop(emergency?.telUri),
          onReport: support == null ? null : () => Navigator.of(ctx).pop(support),
          onCancel: () => Navigator.of(ctx).pop(),
        ),
      );
      if (!mounted || link == null) return;
      _open(link);
    } finally {
      _dialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<bool>>(onlineProvider, (previous, next) {
      final s = ref.read(safetyControllerProvider);
      if (next.value == true && previous?.value == false && s is SafetyFailed && s.offline) {
        unawaited(_ctrl.load());
      }
    });
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SafetyView(
          state: ref.watch(safetyControllerProvider),
          onBack: () => context.canPop() ? context.pop() : context.goScreen('40'),
          onHowToReport: () => unawaited(context.pushScreen('39')),
          onBlockedUsers: () => unawaited(context.pushScreen('41')),
          onGuidelines: () => unawaited(context.pushScreen('68', params: const {'type': 'community_guidelines'})),
          onCall: (Helpline h) => _open(h.telUri),
          onRetry: () => unawaited(_ctrl.load()),
          onEmergency: () => unawaited(_emergency()),
        ),
      ),
    );
  }
}
