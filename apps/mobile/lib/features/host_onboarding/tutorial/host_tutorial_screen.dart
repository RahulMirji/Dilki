import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/tutorial/host_tutorial_controller.dart';
import 'package:dilki_mobile/features/host_onboarding/tutorial/host_tutorial_view.dart';
import 'package:dilki_mobile/features/host_onboarding/tutorial/tutorial_video.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 11A Host Tutorial & Terms. Proceed records `POST /host/terms/accept`, reloads the session
/// (now a host at DONE) and opens 24; the terms
/// link opens 68 with the document type from the API. No back (first-time gate).
class HostTutorialScreen extends ConsumerStatefulWidget {
  const HostTutorialScreen({super.key});

  @override
  ConsumerState<HostTutorialScreen> createState() => _HostTutorialScreenState();
}

class _HostTutorialScreenState extends ConsumerState<HostTutorialScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _accept() async {
    final saved = await ref.read(hostTutorialControllerProvider.notifier).accept();
    if (!saved || !mounted) return;
    final accepted = ref.read(sessionProvider);
    if (accepted != null && isApprovedHost(accepted)) {
      goToSession(context, ref, accepted);
      return;
    }
    // Accepting the terms ends host onboarding: the session now says host, done, and the
    // host app (24) opens only for that session. A failed reload still tries 24.
    try {
      final session = await ref.read(authRepositoryProvider).getSession();
      if (mounted) goToSession(context, ref, session);
    } on AppFailure catch (failure) {
      if (mounted) ref.read(hostTutorialControllerProvider.notifier).sessionReloadFailed(failure: failure);
    }
  }

  void _play() {
    final s = ref.read(hostTutorialControllerProvider);
    final player = ref.read(tutorialVideoPlayerProvider);
    if (s is! TutorialReady || player == null) return;
    final video = s.tutorial.video;
    if (video == null) return;
    ref.read(hostTutorialControllerProvider.notifier).follow(player.play(context, video.url));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(hostTutorialControllerProvider);
    final ctrl = ref.read(hostTutorialControllerProvider.notifier);
    final termsType = s is TutorialReady ? s.tutorial.termsType : null;
    return PopScope(
      canPop: false,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: HostTutorialView(
            state: s,
            online: isOnline(ref),
            scrollController: _scroll,
            onReachedEnd: ctrl.reachedEnd,
            onPlayVideo: s is TutorialReady && s.showVideo ? _play : null,
            onToggle: ctrl.toggle,
            onTerms: () {
              if (termsType != null) context.pushScreen<void>('68', params: {'type': termsType}).ignore();
            },
            onAccept: _accept,
            onRetry: ctrl.load,
          ),
        ),
      ),
    );
  }
}
