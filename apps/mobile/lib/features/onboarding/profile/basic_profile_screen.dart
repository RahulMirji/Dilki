import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/features/onboarding/profile/avatar_choice_sheet.dart';
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_controller.dart';
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_view.dart';
import 'package:dilki_mobile/features/onboarding/profile/camera/avatar_camera_screen.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_api.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/layout/keyboard_scroll.dart';
import 'package:dilki_mobile/shared/widgets/pickers/date_picker_sheet.dart';
import 'package:dilki_mobile/shared/widgets/pickers/state_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 06 Basic Profile, for users and (since the 21 Oct update) hosts.
///
/// The host variant follows the session: `SessionInfo.role` HOST (set by 05's answer, or by
/// `GET /auth/session` when onboarding resumes here) shows the Host-* frames. The next screen is
/// whatever session `POST /users/profile` returns (12 for users, 07 for hosts, 06.1 under 18).
class BasicProfileScreen extends ConsumerStatefulWidget {
  const BasicProfileScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  ConsumerState<BasicProfileScreen> createState() => _BasicProfileScreenState();
}

enum _Picker { date, state }

class _BasicProfileScreenState extends ConsumerState<BasicProfileScreen> {
  final _nickname = TextEditingController();
  final _nicknameFocus = FocusNode();
  final _nicknameKey = GlobalKey();
  final _referral = TextEditingController();
  final _referralFocus = FocusNode();
  final _referralKey = GlobalKey();
  final _scroll = ScrollController();
  final _keyboard = KeyboardOpenedNotifier();
  _Picker? _openPicker;
  bool _photoBusy = false;
  int _presetRun = 0;
  bool _restoringAvatar = true;
  bool _defaultAvatarSeeded = false;
  bool _retryingOptions = false;
  Uint8List? _previewBytes;
  ImageProvider? _preview;

  /// Keep the focused input close to the navigation while the keyboard reduces the viewport.
  static const double _nicknameGap = 16;
  static const double _referralGap = 16;

  BasicProfileController get _ctrl => ref.read(basicProfileControllerProvider.notifier);

  ProfileOptions? get _options => ref.read(profileOptionsProvider).value;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_initAvatar());
    });
    _nicknameFocus.addListener(() {
      if (!_nicknameFocus.hasFocus) unawaited(_ctrl.checkNickname());
    });
    _referralFocus.addListener(() {
      final rules = _options?.referral;
      if (!_referralFocus.hasFocus && rules != null) _ctrl.checkReferral(rules);
    });
  }

  @override
  void dispose() {
    _nickname.dispose();
    _nicknameFocus.dispose();
    _referral.dispose();
    _referralFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _host =>
      ref.read(sessionProvider)?.role == UserRole.host || ref.read(sessionProvider)?.raw['intended_role'] == 'HOST';

  DateTime get _today {
    final now = ref.read(clockProvider)();
    return DateTime(now.year, now.month, now.day);
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      // Reached with `go` after 04 or 05 answered: 05 for a host, 04 for a user (04 sends a
      // woman on to 05 again).
      context.goScreen(_host ? '05' : '04');
    }
  }

  void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> _initAvatar() async {
    await _ctrl.restoreAvatar();
    if (!mounted) return;
    _restoringAvatar = false;
    await _ensureDefaultPreset(_options?.avatar?.gender);
  }

  Future<void> _ensureDefaultPreset(String? gender) async {
    if (_restoringAvatar || gender == null || _photoBusy) return;
    final matching = AvatarPalette.presets.where((p) => p.gender == gender).toList();
    if (matching.isEmpty) return;
    if (_ctrl.dropMismatchedPreset({for (final p in matching) p.id})) {
      _defaultAvatarSeeded = false;
    }
    if (_defaultAvatarSeeded) return;
    if (ref.read(basicProfileControllerProvider).avatar is! NoAvatar) {
      _defaultAvatarSeeded = true;
      return;
    }
    final preset = matching.first;
    _defaultAvatarSeeded = true;
    final run = ++_presetRun;
    try {
      final asset = await rootBundle.load(preset.assetPath);
      if (!mounted || run != _presetRun) return;
      if (ref.read(basicProfileControllerProvider).avatar is! NoAvatar) return;
      _ctrl.seedDefaultPreset(asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes), preset.id);
    } on Object {
      // Keep the form usable even when a bare test bundle omits avatar assets.
    }
  }

  /// The pencil opens personal-photo actions. Character choices stay in the inline picker.
  Future<void> _photo(AvatarRules rules) async {
    if (_photoBusy) return;
    _unfocus();
    setState(() => _photoBusy = true);
    _presetRun++;
    try {
      final currentAvatar = ref.read(basicProfileControllerProvider).avatar;
      final hasPersonalPhoto = currentAvatar is AvatarReady || currentAvatar is AvatarTaken;
      final action = await showAvatarChoiceSheet(
        context,
        hasAvatar: hasPersonalPhoto,
        canRetry: currentAvatar is AvatarTaken,
      );
      if (action == null || !mounted) return;

      switch (action) {
        case TakePhotoAction():
          final shot = await pushAvatarCamera(context);
          if (shot == null || !mounted) return;
          await _ctrl.uploadPickedAvatar(shot, rules);
        case PickGalleryAction():
          final shot = await ref.read(photoPickerProvider).pick(PhotoSource.gallery, maxDimension: rules.maxDimension);
          if (shot == null || !mounted) return;
          await _ctrl.uploadPickedAvatar(shot, rules);
        case RetryPhotoAction():
          if (currentAvatar case AvatarTaken(:final preview)) await _ctrl.uploadAvatar(preview);
        case RemovePhotoAction():
          _ctrl.removeAvatar();
          _defaultAvatarSeeded = false;
      }
    } on Object {
      if (mounted) _ctrl.photoFailed();
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
    if (mounted && ref.read(basicProfileControllerProvider).avatar is NoAvatar) {
      unawaited(_ensureDefaultPreset(rules.gender));
    }
  }

  Future<void> _selectPreset(PresetAvatarTheme preset) async {
    if (_photoBusy || preset.gender != _options?.avatar?.gender) return;
    _unfocus();
    final run = ++_presetRun;
    try {
      final asset = await rootBundle.load(preset.assetPath);
      if (!mounted || run != _presetRun) return;
      await _ctrl.selectPreset(asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes), preset.id);
    } on Object {
      if (mounted) _ctrl.photoFailed();
    }
  }

  Future<void> _pickDate(ProfileOptions options) async {
    _unfocus();
    final l = AppLocalizations.of(context);
    final today = _today;
    setState(() => _openPicker = _Picker.date);
    final picked = await showDatePickerSheet(
      context,
      title: l.profileDobLabel,
      doneLabel: l.profileDatePickerDone,
      dayLabel: l.profileDatePickerDay,
      monthLabel: l.profileDatePickerMonth,
      yearLabel: l.profileDatePickerYear,
      initial:
          ref.read(basicProfileControllerProvider).dateOfBirth ??
          DateTime(today.year - options.minAge, today.month, today.day),
      first: DateTime(today.year - options.maxAge, today.month, today.day),
      last: today,
    );
    if (!mounted) return;
    setState(() => _openPicker = null);
    if (picked != null) _ctrl.setDateOfBirth(picked);
  }

  Future<void> _pickState(ProfileOptions options) async {
    _unfocus();
    final l = AppLocalizations.of(context);
    setState(() => _openPicker = _Picker.state);
    final picked = await showStatePickerSheet(
      context,
      title: l.profileStateSheetTitle,
      searchHint: l.profileStateSearchHint,
      closeLabel: l.profileClose,
      options: [for (final s in options.states) PickerOption(id: s.code, label: s.name)],
      selectedId: ref.read(basicProfileControllerProvider).stateCode,
    );
    if (!mounted) return;
    setState(() => _openPicker = null);
    if (picked != null) _ctrl.setStateCode(picked.id);
  }

  void _toggleReferral() {
    final opening = !ref.read(basicProfileControllerProvider).referralOpen;
    _ctrl.toggleReferral();
    if (opening) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _referralFocus.requestFocus();
      });
    } else {
      _referralFocus.unfocus();
    }
  }

  Future<void> _save() async {
    _unfocus();
    final options = _options;
    if (options == null || ref.read(profileOptionsProvider).hasError) {
      // The options failed to load (Error banner): the button tries again.
      if (_retryingOptions) return;
      setState(() => _retryingOptions = true);
      ref.invalidate(profileOptionsProvider);
      try {
        await ref.read(profileOptionsProvider.future);
      } on Object {
        // The provider owns the visible error; keep it available for another retry.
      } finally {
        if (mounted) setState(() => _retryingOptions = false);
      }
      return;
    }
    final session = await _ctrl.save(options: options, online: ref.read(onlineProvider).value ?? true);
    if (session != null && mounted) {
      goToSession(context, ref, session);
    }
  }

  ImageProvider? _previewOf(AvatarState avatar) {
    final bytes = switch (avatar) {
      AvatarUploading(:final preview) => preview,
      AvatarReady(:final preview) || AvatarTaken(:final preview) || AvatarPreset(:final preview) => preview,
      NoAvatar() || AvatarRejected() => null,
    };
    if (!identical(bytes, _previewBytes)) {
      _previewBytes = bytes;
      _preview = bytes == null ? null : MemoryImage(bytes);
    }
    return _preview;
  }

  String? _nicknameError(AppLocalizations l, NicknameProblem? p) => switch (p) {
    NicknameProblem.rejected => l.profileNicknameRejected,
    NicknameProblem.invalid => l.profileNicknameHelper,
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(basicProfileControllerProvider);
    ref.listen<AsyncValue<ProfileOptions>>(profileOptionsProvider, (_, next) {
      final gender = next.value?.avatar?.gender;
      if (gender != null) unawaited(_ensureDefaultPreset(gender));
    });
    final optionsValue = ref.watch(profileOptionsProvider);
    final options = optionsValue.value;
    final online = isOnline(ref);
    final account = ref.watch(sessionProvider);
    final host = account?.role == UserRole.host || account?.raw['intended_role'] == 'HOST';
    _keyboard.update(context, () {
      if (_nicknameFocus.hasFocus) scrollTargetToTop(_scroll, _nicknameKey, gap: _nicknameGap);
      if (_referralFocus.hasFocus) scrollTargetToTop(_scroll, _referralKey, gap: _referralGap);
    });

    final optionsFailed = optionsValue.hasError && !optionsValue.isLoading;
    final ProfileBanner? banner = !online
        ? ProfileBanner.offline
        : optionsFailed || _retryingOptions || s.failed
        ? ProfileBanner.error
        : null;
    final ButtonUi button = s.saving || _retryingOptions
        ? ButtonUi.loading
        : _ctrl.canSave(options: options, online: online) || (optionsFailed && online)
        ? ButtonUi.enabled
        : ButtonUi.disabled;

    final nickname = s.nickname.trim();
    final avatar = s.avatar;
    final dob = s.dateOfBirth;
    final avatarRules = options?.avatar;
    final referralRules = options?.referral;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: BasicProfileView(
            host: host,
            banner: banner,
            failure: optionsFailed && optionsValue.error != null ? AppFailure.from(optionsValue.error!) : s.failure,
            actionLabel: optionsFailed || _retryingOptions ? l.systemRetry : null,
            nicknameEnabled: options != null,
            avatar: ProfileAvatarUi(
              photo: _previewOf(avatar),
              initial: nickname.isEmpty ? null : nickname.characters.first.toUpperCase(),
              uploading: avatar is AvatarUploading,
              rejected: avatar is AvatarRejected,
              accepted: avatar is AvatarReady || avatar is AvatarTaken,
            ),
            onPhoto: avatarRules == null ? null : () => unawaited(_photo(avatarRules)),
            avatarGender: avatarRules?.gender,
            selectedAvatarPresetId: avatar is AvatarPreset ? avatar.presetId : null,
            onAvatarPreset: avatarRules == null || _photoBusy ? null : (preset) => unawaited(_selectPreset(preset)),
            nicknameController: _nickname,
            nicknameFocus: _nicknameFocus,
            nicknameKey: _nicknameKey,
            nicknameCount: nicknameLength(s.nickname),
            nicknameMax: options?.nicknameMaxLength,
            nicknameFormatters: [if (options != null) LengthLimitingTextInputFormatter(options.nicknameMaxLength)],
            nicknameError: _nicknameError(l, s.nicknameProblem),
            dateOfBirth: dob == null ? null : l.profileDobValue(dob),
            age: dob == null ? null : ageOn(dob, _today),
            minAge: options?.minAge,
            datePickerOpen: _openPicker == _Picker.date,
            stateName: options?.stateByCode(s.stateCode)?.name,
            statePickerOpen: _openPicker == _Picker.state,
            languages: options?.setupLanguages,
            selectedLanguages: s.languages,
            languagesMin: options?.languagesMin,
            languagesMax: options?.setupLanguagesMax,
            onLanguage: options == null
                ? null
                : (code) {
                    _unfocus();
                    _ctrl.toggleLanguage(code, max: options.setupLanguagesMax);
                  },
            referralAvailable: referralRules != null,
            referralOpen: s.referralOpen,
            referralController: _referral,
            referralFocus: _referralFocus,
            referralKey: _referralKey,
            referralFormatters: [if (referralRules != null) LengthLimitingTextInputFormatter(referralRules.maxLength)],
            referralInvalid: s.referralInvalid,
            scrollController: _scroll,
            button: button,
            onBack: _back,
            onSave: () => unawaited(_save()),
            onNicknameChanged: _ctrl.editNickname,
            onDateOfBirth: () {
              if (options != null) unawaited(_pickDate(options));
            },
            onState: () {
              if (options != null) unawaited(_pickState(options));
            },
            onReferralToggle: _toggleReferral,
            onReferralChanged: _ctrl.editReferral,
          ),
        ),
      ),
    );
  }
}
