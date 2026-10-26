import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/match/data/match_repository.dart';
import 'package:frndu_mobile/features/match/radar/radar_controller.dart';
import 'package:frndu_mobile/features/match/radar/radar_view.dart';

/// 15 Matching Radar. Route params: `mode` (`voice` / `video`), optional `photo` and
/// `initial` of the user (from 13). A match opens 17; Cancel and Back go to 13.
class RadarScreen extends ConsumerStatefulWidget {
  const RadarScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<RadarScreen> createState() => _RadarScreenState();
}

class _RadarScreenState extends ConsumerState<RadarScreen> with SingleTickerProviderStateMixin {
  late final MatchMode _mode = widget.params['mode'] == MatchMode.voice.name ? MatchMode.voice : MatchMode.video;
  late final AnimationController _orbit = AnimationController(vsync: this, duration: const Duration(seconds: 12));

  @override
  void initState() {
    super.initState();
    ref.listenManual(radarControllerProvider(_mode), (_, next) {
      if (next.phase == RadarPhase.matched && next.callId != null) {
        context.goScreen('17', params: {'call': next.callId!, 'mode': _mode.name});
      } else if (next.phase == RadarPhase.cancelled) {
        context.goScreen('13');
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
    final s = ref.watch(radarControllerProvider(_mode));
    final ctrl = ref.read(radarControllerProvider(_mode).notifier);
    final photo = widget.params['photo'];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(ctrl.cancel());
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: RadarView(
            mode: _mode,
            phase: s.phase,
            offline: !isOnline(ref),
            photo: photo == null ? null : NetworkImage(photo),
            initial: widget.params['initial'],
            orbitTurns: MediaQuery.disableAnimationsOf(context) ? null : _orbit,
            onCancel: () => unawaited(ctrl.cancel()),
            onTryAgain: () => unawaited(ctrl.start()),
            onBackHome: () => context.goScreen('13'),
          ),
        ),
      ),
    );
  }
}
