import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/match/data/match_repository.dart';
import 'package:dilki_mobile/features/match/radar/radar_controller.dart';
import 'package:dilki_mobile/features/match/radar/radar_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/navigation/back_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 15 Matching Radar. Route params: `mode` (`voice` / `video`), optional `photo` and
/// `initial` of the user (from 13). A match opens 17; Cancel and Back go to 13.
class RadarScreen extends ConsumerStatefulWidget {
  const RadarScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<RadarScreen> createState() => _RadarScreenState();
}

class _RadarScreenState extends ConsumerState<RadarScreen> with SingleTickerProviderStateMixin {
  late final MatchMode _mode = widget.params['mode'] == MatchMode.video.name ? MatchMode.video : MatchMode.voice;
  late final RadarArgs _args = (mode: _mode, languages: widget.params['languages']);
  late final AnimationController _orbit = AnimationController(vsync: this, duration: const Duration(seconds: 12));

  @override
  void initState() {
    super.initState();
    ref.listenManual(radarControllerProvider(_args), (_, next) {
      final matchResult = next.matchResult;
      if (next.phase == RadarPhase.matched && next.callId != null && matchResult != null) {
        context.goScreen('17', params: {'call': next.callId!, 'mode': _mode.name, 'match_result': matchResult});
      } else if (next.phase == RadarPhase.cancelled) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.goScreen('13');
        }
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _orbit.stop();
    } else if (!_orbit.isAnimating) {
      unawaited(_orbit.repeat());
    }
  }

  @override
  void dispose() {
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(radarControllerProvider(_args));
    final ctrl = ref.read(radarControllerProvider(_args).notifier);
    final photo = widget.params['photo'];
    final l = AppLocalizations.of(context);
    final failure = s.failure;
    final code = failure is ApiFailure ? failure.code : null;
    final ended = code == 'QUICK_MATCH_ENDED';
    final permissionBody = switch (code) {
      'QUICK_MATCH_CAMERA_REQUIRED' => l.qmCameraRequired,
      'QUICK_MATCH_MICROPHONE_REQUIRED' => l.qmMicrophoneRequired,
      _ => null,
    };
    return PageBackControl(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) ctrl.leave();
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            body: s.phase == RadarPhase.failed
                ? DilkiBackground(
                    child: SafeArea(
                      child: FailureStateRegion(
                        child: FailureStateCard(
                          title: ended ? l.ringUnavailableTitle : l.homeQuickMatch,
                          failure: permissionBody == null && !ended ? failure : null,
                          fallbackBody:
                              permissionBody ??
                              (ended
                                  ? l.radarNoHostsBody
                                  : code == 'CALL_ALREADY_IN_CALL'
                                  ? l.qmAlreadyInCall
                                  : null),
                          online: isOnline(ref),
                          onRetry: s.cancelPending
                              ? ctrl.cancel
                              : permissionBody != null
                              ? ctrl.openSettings
                              : ctrl.start,
                          retryLabel: permissionBody != null ? l.verifyOpenSettings : null,
                          onBack: ctrl.leave,
                          backLabel: l.radarBackHome,
                        ),
                      ),
                    ),
                  )
                : RadarView(
                    mode: _mode,
                    phase: s.phase,
                    offline: !isOnline(ref),
                    photo: photo == null ? null : NetworkImage(photo),
                    initial: widget.params['initial'],
                    orbitTurns: MediaQuery.disableAnimationsOf(context) ? null : _orbit,
                    onCancel: () => unawaited(ctrl.cancel()),
                    onTryAgain: () => unawaited(ctrl.start()),
                    onBackHome: ctrl.leave,
                  ),
          ),
        ),
      ),
    );
  }
}
