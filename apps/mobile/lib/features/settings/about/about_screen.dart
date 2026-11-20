import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/settings/about/about_controller.dart';
import 'package:dilki_mobile/features/settings/about/about_view.dart';
import 'package:dilki_mobile/features/settings/about/data/app_info_repository.dart';
import 'package:dilki_mobile/features/system/external_links.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Opens an external link; replaceable in tests.
final aboutOpenLinkProvider = Provider<Future<void> Function(String link)>((ref) => openExternalLink);

/// 63 About & App Info, pushed from 40. Legal rows open 68 with the document type; Update and
/// Rate Dilki open the store listing from the config; Copy diagnostic ID copies this install's id.
class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key});

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  String? _toast;
  Timer? _toastTimer;

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    setState(() => _toast = message);
    _toastTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  Future<void> _copyDiagnostic() async {
    final l = AppLocalizations.of(context);
    try {
      final id = await ref.read(diagnosticIdProvider)();
      await Clipboard.setData(ClipboardData(text: id));
      if (mounted) _showToast(l.aboutDiagnosticCopied);
    } on Object {
      if (mounted) _showToast(l.aboutDiagnosticFailed);
    }
  }

  Future<void> _checkUpdate() async {
    final l = AppLocalizations.of(context);
    final ok = await ref.read(aboutControllerProvider.notifier).checkForUpdate();
    if (!ok && mounted) _showToast(l.aboutCheckFailed);
  }

  @override
  Widget build(BuildContext context) {
    final store = storeLink(ref.watch(remoteConfigProvider).value);
    final open = ref.read(aboutOpenLinkProvider);
    final state = ref.watch(aboutControllerProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: AboutView(
          state: state,
          version: ref.watch(appVersionProvider),
          buildNumber: ref.watch(appBuildProvider).value,
          canRate: store != null,
          toast: _toast,
          onBack: () => context.canPop() ? context.pop() : context.goScreen('40'),
          onCheckUpdate: () => unawaited(_checkUpdate()),
          onUpdate: store == null ? null : () => unawaited(open(store)),
          onLegal: (doc) => unawaited(context.pushScreen('68', params: {'type': doc.type})),
          onLicences: () {
            final s = state;
            final url = s is AboutLoaded ? s.info.licencesUrl : null;
            if (url != null) unawaited(open(url));
          },
          onRate: () {
            if (store != null) unawaited(open(store));
          },
          onCopyDiagnostic: () => unawaited(_copyDiagnostic()),
          onRetry: () => unawaited(ref.read(aboutControllerProvider.notifier).load()),
        ),
      ),
    );
  }
}
