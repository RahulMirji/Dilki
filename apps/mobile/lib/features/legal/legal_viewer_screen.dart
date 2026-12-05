import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/features/legal/data/legal_models.dart';
import 'package:dilki_mobile/features/legal/legal_controller.dart';
import 'package:dilki_mobile/features/legal/legal_view.dart';
import 'package:dilki_mobile/features/system/external_links.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 68 Legal Viewer. Route parameters: `type` (terms, privacy, community_guidelines), or the
/// frame `reason` (Default, Privacy-Policy). Opened by the session with neither (new terms to
/// accept) it is the blocking variant. Accept & Continue records acceptance; Back offers
/// sign-out without bypassing the account's required acceptance.
class LegalViewerScreen extends ConsumerStatefulWidget {
  const LegalViewerScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  ConsumerState<LegalViewerScreen> createState() => _LegalViewerScreenState();
}

class _LegalViewerScreenState extends ConsumerState<LegalViewerScreen> {
  final _scroll = ScrollController();
  late final LegalArgs _args = LegalArgs.fromRoute(widget.params, ref.read(sessionProvider));
  double _progress = 0;
  Timer? _toastTimer;

  LegalController get _ctrl => ref.read(legalControllerProvider(_args).notifier);

  @override
  void dispose() {
    _toastTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollMetrics metrics) {
    final progress = readingProgress(metrics);
    if (progress != _progress) setState(() => _progress = progress);
    return false;
  }

  Future<void> _accept() async {
    final session = await _ctrl.accept();
    if (session != null && mounted) goToSession(context, ref, session);
  }

  String? _title(AppLocalizations l) => switch (_args.type) {
    LegalTypes.terms => l.legalTitleTerms,
    LegalTypes.privacy => l.legalTitlePrivacy,
    LegalTypes.communityGuidelines => l.legalTitleCommunityGuidelines,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = legalControllerProvider(_args);
    final s = ref.watch(provider);
    ref.listen(provider.select((v) => v.acceptError), (_, error) {
      _toastTimer?.cancel();
      if (error != null) _toastTimer = Timer(const Duration(seconds: 4), _ctrl.clearAcceptError);
    });
    final link = ref.watch(remoteConfigProvider).value?.links['legal_${_args.type}'];
    final ready = s.content is LegalReady;
    // The system text size picks the starting step; the A buttons change it for this screen.
    final large = s.large ?? MediaQuery.textScalerOf(context).scale(1) > 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: !_args.blocking,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: NotificationListener<ScrollMetricsNotification>(
            onNotification: (n) => _onScroll(n.metrics),
            child: NotificationListener<ScrollUpdateNotification>(
              onNotification: (n) => _onScroll(n.metrics),
              child: LegalView(
                title: _title(l),
                blocking: _args.blocking,
                language: s.language,
                large: large,
                content: s.content,
                progress: ready ? _progress : 0,
                scrollController: _scroll,
                agreed: s.agreed,
                accepting: s.accepting,
                toast: s.acceptError == null
                    ? null
                    : FailureMessage.resolve(
                        l,
                        failure: s.acceptFailure,
                        title: l.genericError,
                        online: isOnline(ref),
                      ).description,
                onBack: () => context.backToPrevious(),
                onLanguage: _ctrl.selectLanguage,
                onTextSize: _ctrl.setLarge,
                onRetry: _ctrl.retry,
                onOpenInBrowser: link == null ? null : () => unawaited(openExternalLink(link)),
                onAgree: ready && !s.accepting ? _ctrl.setAgreed : null,
                onAccept: ready && s.agreed ? () => unawaited(_accept()) : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
