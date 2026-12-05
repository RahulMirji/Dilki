import 'dart:async';

import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/calls/data/call_peer_photo.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/ended/call_ended_controller.dart';
import 'package:dilki_mobile/features/calls/ended/call_ended_view.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// A retry offers the real host only while the server still admits a voice call.
final _callAgainProvider = FutureProvider.autoDispose.family<bool, ({String id, CallKind kind})>((ref, key) async {
  final host = await ref.watch(hostsRepositoryProvider).profile(key.id);
  return host.status == HostStatus.online &&
      (key.kind == CallKind.video
          ? (host.nonBillableVideo || host.videoRate != null)
          : (host.nonBillableVoice || host.voiceRate != null));
});

/// 23 Call Ended. Route param `call` (required; missing -> Home 13). Users leave to 13, hosts to 24;
/// back does the same, so the ended call never returns.
class CallEndedScreen extends ConsumerStatefulWidget {
  const CallEndedScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<CallEndedScreen> createState() => _CallEndedScreenState();
}

class _CallEndedScreenState extends ConsumerState<CallEndedScreen> {
  final _comment = TextEditingController();
  final _commentFocus = FocusNode();
  late final String? _callId = switch (widget.params['call']) {
    final id? when id.isNotEmpty => id,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    if (_callId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.goScreen('13');
      });
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  void _leave(CallRole? role) => context.goScreen(role == CallRole.host ? '24' : '13');

  @override
  Widget build(BuildContext context) {
    final id = _callId;
    if (id == null) return const DilkiBackground(child: SizedBox.expand());
    final l = AppLocalizations.of(context);
    final provider = callEndedControllerProvider(id);
    final state = ref.watch(provider);
    final ctrl = ref.read(provider.notifier);
    ref.listen(provider, (prev, next) {
      if (next is CallEndedLoaded && next.done && !(prev is CallEndedLoaded && prev.done)) _leave(next.summary.role);
    });
    final role = state is CallEndedLoaded ? state.summary.role : null;
    final peerId = state is CallEndedLoaded && role == CallRole.user ? state.summary.counterpart.id : null;
    final kind = state is CallEndedLoaded ? state.summary.kind : CallKind.voice;
    final canCallAgain =
        peerId != null && (ref.watch(_callAgainProvider((id: peerId, kind: kind))).asData?.value ?? false);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leave(role);
        },
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          body: switch (state) {
            CallEndedLoading() => DilkiBackground(
              child: Center(
                child: Semantics(
                  label: l.endedLoading,
                  liveRegion: true,
                  child: const DilkiSpinner(color: AppColors.blue),
                ),
              ),
            ),
            CallEndedFailed(:final failure) => DilkiBackground(
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: FailureStateCard(
                      title: l.endedLoadErrorTitle,
                      failure: failure,
                      onRetry: () => unawaited(ctrl.load()),
                      retryLabel: l.endedRetry,
                      onBack: () => _leave(null),
                      backLabel: l.endedDone,
                    ),
                  ),
                ),
              ),
            ),
            final CallEndedLoaded s => CallEndedView(
              summary: s.summary,
              rating: s.rating,
              selectedTags: s.tags,
              commentController: _comment,
              commentFocus: _commentFocus,
              addFriend: s.addFriend,
              addFavorite: s.addFavorite,
              submitting: s.submitting,
              banner: s.banner,
              photo: callPeerPhotoImage(ref, s.summary.counterpart.photoUrl),
              onCallAgain: canCallAgain
                  ? () => context.goScreen('17', params: {'host': peerId, 'mode': kind.wire})
                  : null,
              onClose: () => _leave(s.summary.role),
              onSkip: () => _leave(s.summary.role),
              onSubmit: () => unawaited(ctrl.submit(_comment.text)),
              onRatingChanged: ctrl.setRating,
              onTagToggled: ctrl.toggleTag,
              onFriendToggled: ctrl.toggleFriend,
              onFavoriteToggled: ctrl.toggleFavorite,
              onReport: () => context.pushScreen('39', params: {'call': id}),
            ),
          },
        ),
      ),
    );
  }
}
