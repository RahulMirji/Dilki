import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/host_ops/profile/data/host_profile_repository.dart';
import 'package:dilki_mobile/features/host_ops/profile/host_profile_controller.dart';
import 'package:dilki_mobile/features/host_ops/profile/host_profile_view.dart';
import 'package:dilki_mobile/features/settings/profile/profile_logout.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/adaptive_scroll_body.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 26 Host Profile, the "My profile" tab root of the host shell.
class HostProfileScreen extends ConsumerStatefulWidget {
  const HostProfileScreen({super.key});

  @override
  ConsumerState<HostProfileScreen> createState() => _HostProfileScreenState();
}

class _HostProfileScreenState extends ConsumerState<HostProfileScreen> {
  final _scroll = ScrollController();
  final _greetingController = TextEditingController();
  final _greetingFocus = FocusNode();

  /// The unsaved-changes dialog is open. A second leave while it is open is ignored.
  bool _dialogOpen = false;
  bool _loggingOut = false;

  /// Hides the "Saved" toast after a moment.
  Timer? _toastTimer;

  HostProfileController get _ctrl => ref.read(hostProfileControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _greetingFocus.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _greetingFocus.removeListener(_onFocusChanged);
    _scroll.dispose();
    _greetingController.dispose();
    _greetingFocus.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  /// Keeps the text field in step with the state (after a save, a discard, or the 120 cap).
  void _syncGreeting(String value) {
    if (_greetingController.text == value) return;
    _greetingController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  /// Asks what to do with unsaved edits. Returns true when the screen may be left.
  Future<bool> _confirmLeave() async {
    if (_dialogOpen) return false;
    final s = ref.read(hostProfileControllerProvider);
    if (s is! HostProfileLoaded || !s.dirty) return true;
    _dialogOpen = true;
    final choice = await showDilkiDialog<bool>(
      context,
      barrierDismissible: false,
      builder: (ctx) {
        final strings = AppLocalizations.of(ctx);
        return DilkiDialog(
          title: strings.hostProfileUnsavedTitle,
          body: strings.hostProfileUnsavedBody,
          actions: [
            DilkiButton(label: strings.hostProfileSave, onPressed: () => Navigator.of(ctx).pop(true)),
            DilkiButton(
              label: strings.hostProfileDiscard,
              kind: DilkiButtonKind.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
          ],
        );
      },
    );
    _dialogOpen = false;
    if (!mounted || choice == null) return false;
    if (choice) return _ctrl.save(); // A failed save keeps the screen open with the banner.
    _ctrl.discard();
    return true;
  }

  /// Opens the languages editor as a sheet. The profile is read again when it comes back,
  /// unless the host has edits that must not be replaced.
  Future<void> _editLanguages() async {
    await context.pushScreen<void>('09A', params: {'as': 'sheet'});
    if (!mounted) return;
    final s = ref.read(hostProfileControllerProvider);
    if (s is HostProfileLoaded && s.dirty) return;
    unawaited(_ctrl.load());
  }

  Future<void> _logOut() async {
    if (_loggingOut) return;
    _loggingOut = true;
    try {
      FocusScope.of(context).unfocus();
      if (!await _confirmLeave() || !mounted) return;
      await confirmProfileLogout(context, ref);
    } finally {
      _loggingOut = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<HostProfileState>(hostProfileControllerProvider, (previous, next) {
      if (next is HostProfileLoaded) {
        _syncGreeting(next.greeting);
        final wasShown = previous is HostProfileLoaded && previous.toast;
        if (next.toast && !wasShown) {
          _toastTimer?.cancel();
          _toastTimer = Timer(const Duration(seconds: 2), () {
            if (mounted) _ctrl.clearToast();
          });
        }
      }
    });
    final strings = AppLocalizations.of(context);
    final s = ref.watch(hostProfileControllerProvider);
    final online = isOnline(ref);

    final body = switch (s) {
      HostProfileLoading() => DilkiBackground(
        child: SafeArea(
          bottom: false,
          child: AdaptiveScrollBody(
            mainAxisAlignment: MainAxisAlignment.center,
            padding: EdgeInsets.only(
              top: 24,
              bottom: DilkiBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom) + 24,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: DilkiSpinner(color: AppColors.blue)),
                    const SizedBox(height: 24),
                    DilkiButton(
                      label: strings.settingsLogOut,
                      kind: DilkiButtonKind.destructive,
                      onPressed: () => unawaited(_logOut()),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      HostProfileFailed() => DilkiBackground(
        child: SafeArea(
          bottom: false,
          child: AdaptiveScrollBody(
            mainAxisAlignment: MainAxisAlignment.center,
            padding: EdgeInsets.only(
              top: 24,
              bottom: DilkiBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom) + 24,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: EmptyState(
                  glyph: LucideGlyph.cloudOff,
                  title: strings.hostProfileLoadError,
                  actionGap: 20,
                  actions: [
                    Center(
                      child: SizedBox(
                        width: 160,
                        child: DilkiButton(
                          label: strings.hostProfileRetry,
                          kind: DilkiButtonKind.secondary,
                          onPressed: () => unawaited(_ctrl.load()),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DilkiButton(
                      label: strings.settingsLogOut,
                      kind: DilkiButtonKind.destructive,
                      onPressed: () => unawaited(_logOut()),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      final HostProfileLoaded loaded => HostProfileView(
        cover: _coverLook(loaded),
        coverImage: loaded.saved.cover.url == null ? null : NetworkImage(loaded.saved.cover.url!),
        coverProgress: 0,
        greeting: loaded.greeting,
        greetingFocused: _greetingFocus.hasFocus,
        atLimit: loaded.atLimit,
        greetingController: _greetingController,
        greetingFocusNode: _greetingFocus,
        languages: loaded.saved.languages,
        save: loaded.saving ? HostSaveLook.loading : (loaded.dirty ? HostSaveLook.primary : HostSaveLook.hidden),
        banner: !online ? HostBannerLook.offline : (loaded.saveFailed ? HostBannerLook.error : HostBannerLook.none),
        toast: loaded.toast,
        // The dialog is the real route (`showDilkiDialog`), not the overlay of the frame.
        unsavedDialog: false,
        scrollController: _scroll,
        // Media capture is not part of this build; the cover upload fails quietly (see controller).
        onCover: () => unawaited(_ctrl.uploadCover()),
        onGreetingChanged: _ctrl.editGreeting,
        onEditLanguages: () => unawaited(_editLanguages()),
        onAccount: () => unawaited(context.pushScreen<void>('40')),
        onSwitchUser: () => unawaited(_switchToUser()),
        onLogOut: () => unawaited(_logOut()),
        onSave: () => unawaited(_ctrl.save()),
        onDialogSave: null,
        onDialogDiscard: null,
      ),
    };

    final dirty = s is HostProfileLoaded && s.dirty;
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_leaveAfterCheck());
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: AppShell(
          tab: ShellTab.hostProfile,
          // Another tab, or Switch to User view, would drop the edits: ask first.
          confirmLeave: _confirmLeave,
          overlay: body is HostProfileView ? body.overlay(context) : null,
          child: body,
        ),
      ),
    );
  }

  Future<void> _switchToUser() async {
    if (await _confirmLeave() && mounted) context.goScreen('13');
  }

  Future<void> _leaveAfterCheck() async {
    final ok = await _confirmLeave();
    if (ok && mounted) Navigator.of(context).pop();
  }

  HostCoverLook _coverLook(HostProfileLoaded loaded) => switch (loaded.saved.cover.status) {
    ProfileMediaStatus.none => loaded.saved.cover.url == null ? HostCoverLook.empty : HostCoverLook.photo,
    ProfileMediaStatus.approved => HostCoverLook.photo,
    ProfileMediaStatus.underReview => HostCoverLook.review,
    ProfileMediaStatus.rejected => HostCoverLook.rejected,
  };
}
