import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/legal/data/legal_models.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_api.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/settings/data/theme_choice.dart';
import 'package:dilki_mobile/features/settings/profile/profile_logout.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_controller.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_view.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart' hide appVersionProvider;
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/welcome/language_sheet.dart';
import 'package:dilki_mobile/shared/data/account_avatar_image.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Account settings used directly by both Profile tabs. Route 40 also supports a pushed host account page.
class SettingsProfileScreen extends ConsumerStatefulWidget {
  const SettingsProfileScreen({super.key, this.hostTabRoot = false});
  final bool hostTabRoot;

  @override
  ConsumerState<SettingsProfileScreen> createState() => _SettingsProfileScreenState();
}

class _SettingsProfileScreenState extends ConsumerState<SettingsProfileScreen> {
  bool _loggingOut = false;

  bool get _host => isApprovedHostOrNull(ref.read(sessionProvider));

  @override
  void initState() {
    super.initState();
    // A retained shell summary may predate a recharge or paid interaction on another tab.
    if (ref.read(shellControllerProvider) is ShellLoaded) {
      unawaited(ref.read(shellControllerProvider.notifier).refresh());
    }
  }

  void _retry() {
    unawaited(ref.read(settingsProfileControllerProvider.notifier).load());
    if (ref.read(profileOptionsProvider).hasError) ref.invalidate(profileOptionsProvider);
  }

  Future<void> _logOut() async {
    if (_loggingOut) return;
    _loggingOut = true;
    try {
      await confirmProfileLogout(context, ref);
    } finally {
      _loggingOut = false;
    }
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
        if (mounted) unawaited(ref.read(shellControllerProvider.notifier).refresh());
      case SettingsDestination.wallet:
        await context.pushScreen<void>('30');
        if (mounted) unawaited(ref.read(shellControllerProvider.notifier).refresh());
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

  @override
  Widget build(BuildContext context) {
    ref.listen(onlineProvider, (previous, next) {
      if (previous?.value == false && next.value == true && ref.read(profileOptionsProvider).hasError) {
        ref.invalidate(profileOptionsProvider);
      }
    });
    final host = isApprovedHostOrNull(ref.watch(sessionProvider));
    final features = ref.watch(remoteConfigProvider).value?.features;
    final state = ref.watch(settingsProfileControllerProvider);
    final shell = ref.watch(shellControllerProvider);
    final summary = shell is ShellLoaded ? shell.summary : null;
    final optionState = ref.watch(profileOptionsProvider);
    final options = optionState.value;
    final profile = state is SettingsProfileLoaded ? state.profile : null;
    final avatarUrl = switch (state) {
      SettingsProfileLoaded(:final profile) => profile.avatarUrl,
      _ => summary?.avatarUrl,
    };
    final view = SettingsProfileView(
      state: state,
      host: host,
      tabRoot: !host || widget.hostTabRoot,
      online: isOnline(ref),
      showTheme: features?[ThemeChoice.featureFlag] == true,
      theme: ref.watch(themeChoiceProvider),
      version: ref.watch(appVersionProvider),
      avatarImage: accountAvatarImage(ref, avatarUrl),
      fallbackName: summary?.nickname,
      diamondBalance: summary == null
          ? null
          : diamondAmount(
              summary.balanceSubunits ?? summary.diamondBalance,
              denomination: summary.subunitsPerDiamond,
              locale: Localizations.localeOf(context).toLanguageTag(),
            ),
      stateName: options?.stateByCode(profile?.stateCode)?.name,
      languageNames: {for (final choice in options?.languages ?? const <ProfileChoice>[]) choice.code: choice.name},
      optionsFailed: optionState.hasError,
      optionsFailure: optionState.hasError ? AppFailure.from(optionState.error!) : null,
      onBack: () => context.canPop() ? context.pop() : context.goScreen(_host ? '26' : '13'),
      onRetry: _retry,
      onOpen: (d) => unawaited(_open(d)),
    );
    final page = AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: !host || widget.hostTabRoot
          ? AppShell(tab: host ? ShellTab.hostProfile : ShellTab.profile, dashboardStyle: true, child: view)
          : Scaffold(body: view),
    );
    return page;
  }
}
