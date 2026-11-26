import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/legal/data/legal_models.dart';
import 'package:dilki_mobile/features/settings/data/theme_choice.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_controller.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_view.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart' hide appVersionProvider;
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/welcome/language_sheet.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/data/account_avatar_image.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 40 Profile & Settings. The Profile tab root of the user bar; a host opens it from 26
/// ("Account settings") as a pushed page with a back button.
class SettingsProfileScreen extends ConsumerStatefulWidget {
  const SettingsProfileScreen({super.key});

  @override
  ConsumerState<SettingsProfileScreen> createState() => _SettingsProfileScreenState();
}

class _SettingsProfileScreenState extends ConsumerState<SettingsProfileScreen> {
  Timer? _toastTimer;
  bool _idCopied = false;
  final _loggingOut = ValueNotifier<bool>(false);

  bool get _host => isApprovedHostOrNull(ref.read(sessionProvider));

  @override
  void dispose() {
    _toastTimer?.cancel();
    _loggingOut.dispose();
    super.dispose();
  }

  Future<void> _copy(String id) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    unawaited(SemanticsService.sendAnnouncement(View.of(context), l.settingsIdCopied, Directionality.of(context)));
    _toastTimer?.cancel();
    setState(() => _idCopied = true);
    _toastTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _idCopied = false);
    });
  }

  Future<void> _open(SettingsDestination d) async {
    switch (d) {
      case SettingsDestination.editProfile:
        await context.pushScreen<void>('40.1');
        // Back from 40.1: show the saved name and photo here and in the drawer.
        if (!mounted) return;
        unawaited(ref.read(settingsProfileControllerProvider.notifier).load());
        unawaited(ref.read(shellControllerProvider.notifier).refresh());
      case SettingsDestination.notifications:
        await context.pushScreen<void>('60');
      case SettingsDestination.language:
        await showLanguageSheet(context);
      case SettingsDestination.theme:
        await _theme();
      case SettingsDestination.purchaseHistory:
        await context.pushScreen<void>('31');
      case SettingsDestination.blocked:
        await context.pushScreen<void>('41');
      case SettingsDestination.help:
        await context.pushScreen<void>('65');
      case SettingsDestination.safety:
        await context.pushScreen<void>('59');
      case SettingsDestination.about:
        await context.pushScreen<void>('63');
      case SettingsDestination.terms:
        await context.pushScreen<void>('68', params: {'type': LegalTypes.terms});
      case SettingsDestination.privacy:
        await context.pushScreen<void>('68', params: {'type': LegalTypes.privacy});
      case SettingsDestination.logOut:
        await _logOut();
      case SettingsDestination.delete:
        await context.pushScreen<void>('42');
    }
  }

  Future<void> _theme() => showDilkiSheet<void>(
    context,
    builder: (ctx) => Consumer(
      builder: (ctx, ref, _) => ThemeSheet(
        selected: ref.watch(themeChoiceProvider),
        onSelect: (c) {
          unawaited(ref.read(themeChoiceProvider.notifier).set(c));
          Navigator.of(ctx).pop();
        },
      ),
    ),
  );

  Future<void> _logOut() async {
    await showDilkiDialog<void>(
      context,
      barrierDismissible: false,
      builder: (ctx) => ValueListenableBuilder<bool>(
        valueListenable: _loggingOut,
        builder: (ctx, busy, _) => SettingsLogOutDialog(
          busy: busy,
          onCancel: () => Navigator.of(ctx).pop(),
          onConfirm: () async {
            if (_loggingOut.value) return;
            _loggingOut.value = true;
            try {
              // Local sign-out first; the router guard then opens 01 and drops this dialog.
              await ref.read(signOutProvider)();
            } finally {
              if (mounted) _loggingOut.value = false;
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final host = isApprovedHostOrNull(ref.watch(sessionProvider));
    final features = ref.watch(remoteConfigProvider).value?.features;
    final state = ref.watch(settingsProfileControllerProvider);
    final avatarUrl = switch (state) {
      SettingsProfileLoaded(:final profile) => profile.avatarUrl,
      _ => null,
    };
    final view = SettingsProfileView(
      state: state,
      host: host,
      online: isOnline(ref),
      showTheme: features?[ThemeChoice.featureFlag] == true,
      theme: ref.watch(themeChoiceProvider),
      version: ref.watch(appVersionProvider),
      avatarImage: accountAvatarImage(ref, avatarUrl),
      onBack: () => context.canPop() ? context.pop() : context.goScreen(_host ? '26' : '13'),
      onCopyId: (id) => unawaited(_copy(id)),
      onRetry: () => unawaited(ref.read(settingsProfileControllerProvider.notifier).load()),
      onOpen: (d) => unawaited(_open(d)),
    );
    final toast = _idCopied ? SettingsIdCopiedToast(host: host) : null;
    final page = AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: host
          ? Scaffold(
              body: Stack(fit: StackFit.expand, children: [view, ?toast]),
            )
          : AppShell(
              tab: ShellTab.profile,
              overlay: toast == null ? null : Stack(fit: StackFit.expand, children: [toast]),
              child: view,
            ),
    );
    return page;
  }
}
