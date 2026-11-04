import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/core/session/session_info.dart';
import 'package:frndu_mobile/features/onboarding/gender/top_notice.dart';
import 'package:frndu_mobile/features/verification/languages/languages_controller.dart';
import 'package:frndu_mobile/features/verification/languages/languages_view.dart';
import 'package:go_router/go_router.dart';

/// 09A Host Languages. In the flow (after 06) Continue opens 07 (for host) or 06A (for user);
/// as a sheet (from 24 / 26, `?as=sheet`) Save closes it with `true`.
class LanguagesScreen extends ConsumerStatefulWidget {
  const LanguagesScreen({super.key, this.asSheet = false});
  final bool asSheet;

  @override
  ConsumerState<LanguagesScreen> createState() => _LanguagesScreenState();
}

class _LanguagesScreenState extends ConsumerState<LanguagesScreen> {
  final _search = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await ref.read(languagesControllerProvider.notifier).save();
    if (!saved || !mounted) return;
    if (widget.asSheet) {
      context.pop(true);
    } else {
      final host = ref.read(sessionProvider)?.role == UserRole.host;
      context.goScreen(host ? '07' : '06A');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(languagesControllerProvider);
    final online = isOnline(ref);
    final ctrl = ref.read(languagesControllerProvider.notifier);
    final body = switch (s) {
      LanguagesLoading() => const LanguagesBodyLoading(),
      LanguagesFailed() => const LanguagesBodyFailed(),
      LanguagesLoaded(:final visible, :final selected, :final max) => LanguagesBodyList(
        visible: visible,
        selected: selected,
        max: max,
      ),
    };
    final loaded = s is LanguagesLoaded ? s : null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: widget.asSheet ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: LanguagesView(
          asSheet: widget.asSheet,
          body: body,
          notice: !online
              ? TopNotice.offline
              : loaded?.saveFailed ?? false
              ? TopNotice.error
              : null,
          buttonEnabled: online && (loaded?.canSave ?? false),
          saving: loaded?.saving ?? false,
          search: _search,
          searchFocus: _focus,
          onSearch: ctrl.search,
          onToggle: ctrl.toggle,
          onRetry: ctrl.load,
          onBack: () => context.canPop() ? context.pop() : context.goScreen('06'),
          onSave: _save,
        ),
      ),
    );
  }
}
