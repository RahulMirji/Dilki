import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/settings/help/data/help_repository.dart';
import 'package:frndu_mobile/features/settings/help/help_controller.dart';
import 'package:frndu_mobile/features/settings/help/help_view.dart';
import 'package:frndu_mobile/features/system/external_links.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

/// Opens an external link; replaceable in tests.
final helpOpenLinkProvider = Provider<Future<void> Function(String link)>((ref) => openExternalLink);

/// 65 Help Center, pushed from 40. Back from a category or a search goes to the help home first.
/// Contact Support opens `links.support` from `GET /config` (66 is not built yet).
class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({super.key});

  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  String? _toast;
  Timer? _toastTimer;

  HelpController get _ctrl => ref.read(helpControllerProvider.notifier);

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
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

  Future<void> _feedback(String id, bool helpful) async {
    final l = AppLocalizations.of(context);
    if (await _ctrl.feedback(id, helpful: helpful) && mounted) _showToast(l.helpThanks);
  }

  /// Back: a search or a category returns to the help home, the home leaves the screen.
  void _back() {
    final query = ref.read(helpControllerProvider).query;
    if (query is! HelpHome) {
      _search.clear();
      _focus.unfocus();
      unawaited(_ctrl.home());
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.goScreen('40');
    }
  }

  @override
  Widget build(BuildContext context) {
    final support = ref.watch(remoteConfigProvider).value?.links['support'];
    final atHome = ref.watch(helpControllerProvider.select((s) => s.query is HelpHome));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: atHome,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: HelpView(
            state: ref.watch(helpControllerProvider),
            searchController: _search,
            searchFocus: _focus,
            toast: _toast,
            onBack: _back,
            onSearch: _ctrl.search,
            onCategory: (c) {
              _focus.unfocus();
              unawaited(_ctrl.openCategory(c));
            },
            onToggle: _ctrl.toggle,
            onFeedback: (id, helpful) => unawaited(_feedback(id, helpful)),
            onRetry: () => unawaited(_ctrl.retry()),
            onContact: support == null ? null : () => unawaited(ref.read(helpOpenLinkProvider)(support)),
          ),
        ),
      ),
    );
  }
}
