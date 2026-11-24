@Tags(['parity'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/settings/data/my_profile.dart';
import 'package:dilki_mobile/features/settings/data/theme_choice.dart';
import 'package:dilki_mobile/features/settings/deletion/deletion_view.dart';
import 'package:dilki_mobile/features/settings/edit/edit_profile_view.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_controller.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_view.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/l10n/app_localizations_en.dart';
import 'package:dilki_mobile/shared/widgets/pickers/state_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

// Test fixtures: the accounts the frames show (`ME` in _gen/lib2.py, Priya for the host).
final _priya = MemoryImage(File('test/fixtures/photos/priya.jpg').readAsBytesSync());

MyProfile _me({String nickname = 'Aarav'}) => MyProfile(
  nickname: nickname,
  publicId: '4821930',
  avatarUrl: null,
  dateOfBirth: DateTime(1998, 3, 12),
  gender: null,
  stateCode: 'KA',
  languageCodes: const ['hi', 'en'],
);

void _noop() {}

final _en = AppLocalizationsEn();
final _options = ProfileOptions.fromJson(jsonDecode(File('test/fixtures/profile/options.json').readAsStringSync()));

/// 40.1 draws five of the language chips (Hindi, English, Kannada, Tamil, Telugu).
final _frameLanguages = _options.languages.take(5).toList();

/// A modal over its screen, as the route draws it: scrim, then the sheet at the bottom.
Widget _sheetOverlay(Widget sheet) => Stack(
  fit: StackFit.expand,
  children: [
    ColoredBox(color: AppColors.scrim),
    Align(alignment: Alignment.bottomCenter, child: sheet),
  ],
);

Widget _dialogOverlay(Widget dialog) => Stack(
  fit: StackFit.expand,
  children: [
    ColoredBox(color: AppColors.scrim),
    dialog,
  ],
);

Future<void> _s40(
  WidgetTester t,
  String frame, {
  bool host = false,
  bool online = true,
  double scroll = 0,
  Widget? overlay,
}) async {
  final scrollController = ScrollController(initialScrollOffset: scroll);
  addTearDown(scrollController.dispose);
  final view = SettingsProfileView(
    state: SettingsProfileLoaded(host ? _me(nickname: 'Priya') : _me()),
    host: host,
    online: online,
    // The frames draw the Theme row: the `theme_picker` flag is on for them.
    showTheme: !host,
    theme: ThemeChoice.system,
    version: '1.0.0',
    avatarImage: host ? _priya : null,
    scrollController: scrollController,
    onBack: _noop,
    onCopyId: (_) {},
    onRetry: _noop,
    onOpen: (_) {},
  );
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: host
          ? Stack(fit: StackFit.expand, children: [view, ?overlay])
          : AppShellView(tab: ShellTab.profile, unreadChats: 0, onTab: (_) {}, overlay: overlay, child: view),
    ),
  );
  await expectParity(t, frame);
}

Future<void> _s401(
  WidgetTester t,
  String frame, {
  String nickname = 'Aarav',
  bool focus = false,
  bool canSave = false,
  bool saving = false,
  String? error,
  EditProfileToast? toast,
  Widget? overlay,
}) async {
  final controller = TextEditingController(text: nickname);
  final focusNode = FocusNode();
  addTearDown(controller.dispose);
  addTearDown(focusNode.dispose);
  final view = EditProfileView(
    body: EditProfileBody.form,
    online: true,
    toast: toast,
    form: EditProfileForm(
      nicknameController: controller,
      nicknameFocus: focusNode,
      nicknameCount: nickname.length,
      nicknameMax: 20,
      nicknameError: error,
      stateName: 'Karnataka',
      dateOfBirth: DateTime(1998, 3, 12),
      age: 28,
      gender: _en.genderMale,
      languages: _frameLanguages,
      selectedLanguages: const ['hi', 'en'],
      languagesMax: 5,
      avatarImage: null,
      avatarInitial: 'A',
      uploading: false,
      canSave: canSave,
      saving: saving,
    ),
    onBack: _noop,
    onRetry: _noop,
    onPhoto: _noop,
    onNicknameChanged: (_) {},
    onState: _noop,
    onLocked: (_) {},
    onLanguage: (_) {},
    onSave: _noop,
  );
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(fit: StackFit.expand, children: [view, ?overlay]),
    ),
  );
  if (focus) {
    focusNode.requestFocus();
    await t.pump();
    await t.pump();
  }
  await expectParity(t, frame);
}

Future<void> _s42(WidgetTester t, String frame, {bool checked = false, bool payout = false, Widget? overlay}) async {
  final view = DeletionView(
    body: DeletionBody.form,
    online: true,
    form: DeletionForm(
      diamondBalance: 1250,
      checked: checked,
      canDelete: checked && !payout,
      sendingCode: false,
      payoutBanner: payout ? _en.deletionPayoutPending('10,000 diamonds') : null,
    ),
    onBack: _noop,
    onRetry: _noop,
    onChecked: (_) {},
    onDelete: _noop,
  );
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(fit: StackFit.expand, children: [view, ?overlay]),
    ),
  );
  await expectParity(t, frame);
}

Widget _otpSheet({required bool deleting}) {
  final controller = TextEditingController(text: '482913');
  final focus = FocusNode();
  addTearDown(controller.dispose);
  addTearDown(focus.dispose);
  return _sheetOverlay(
    DeletionOtpSheet(
      phone: '+91 98765 43210',
      length: 6,
      controller: controller,
      focusNode: focus,
      resend: const DeletionResendIn(Duration(seconds: 42)),
      deleting: deleting,
      onChanged: (_) {},
      onConfirm: _noop,
      onResend: _noop,
      onClose: _noop,
    ),
  );
}

void main() {
  group('40 Profile & Settings parity', () {
    testWidgets('Default', (t) => _s40(t, '40_Profile-Settings_Default'));
    testWidgets('Scrolled', (t) => _s40(t, '40_Profile-Settings_Scrolled', scroll: 520));
    testWidgets(
      'ID-Copied',
      (t) => _s40(
        t,
        '40_Profile-Settings_ID-Copied',
        overlay: const Stack(fit: StackFit.expand, children: [SettingsIdCopiedToast(host: false)]),
      ),
    );
    testWidgets(
      'Theme-Sheet',
      (t) => _s40(
        t,
        '40_Profile-Settings_Theme-Sheet',
        overlay: _sheetOverlay(ThemeSheet(selected: ThemeChoice.system, onSelect: (_) {})),
      ),
    );
    testWidgets(
      'Log-Out-Dialog',
      (t) => _s40(
        t,
        '40_Profile-Settings_Log-Out-Dialog',
        scroll: 520,
        overlay: _dialogOverlay(const SettingsLogOutDialog(busy: false, onConfirm: _noop, onCancel: _noop)),
      ),
    );
    testWidgets(
      'Logging-Out',
      (t) => _s40(
        t,
        '40_Profile-Settings_Logging-Out',
        scroll: 520,
        overlay: _dialogOverlay(const SettingsLogOutDialog(busy: true, onConfirm: _noop, onCancel: _noop)),
      ),
    );
    testWidgets('Host-Account', (t) => _s40(t, '40_Profile-Settings_Host-Account', host: true));
    testWidgets('Offline', (t) => _s40(t, '40_Profile-Settings_Offline', online: false));
  });

  group('40.1 Edit Profile parity', () {
    testWidgets('Default', (t) => _s401(t, '40.1_Edit-Profile_Default'));
    testWidgets(
      'Editing',
      (t) => _s401(t, '40.1_Edit-Profile_Editing', nickname: 'Aarav_K', focus: true, canSave: true),
    );
    testWidgets(
      'Nickname-Error',
      (t) => _s401(t, '40.1_Edit-Profile_Nickname-Error', nickname: 'Aa', error: _en.editProfileNicknameInvalid),
    );
    testWidgets(
      'Locked-Field-Toast',
      (t) => _s401(t, '40.1_Edit-Profile_Locked-Field-Toast', toast: EditProfileToast.dobLocked),
    );
    testWidgets(
      'State-Sheet',
      (t) => _s401(
        t,
        '40.1_Edit-Profile_State-Sheet',
        overlay: _sheetOverlay(
          StatePickerSheet(
            title: _en.profileStateSheetTitle,
            searchHint: _en.profileStateSearchHint,
            closeLabel: _en.profileClose,
            options: [for (final s in _options.states) PickerOption(id: s.code, label: s.name)],
            selectedId: 'KA',
            initialScrollOffset: 10 * StatePickerSheet.rowHeight,
            onSelect: (_) {},
            onClose: _noop,
          ),
        ),
      ),
    );
    testWidgets(
      'Photo-Sheet',
      (t) => _s401(t, '40.1_Edit-Profile_Photo-Sheet', overlay: _sheetOverlay(EditPhotoSheet(onSelect: (_) {}))),
    );
    testWidgets(
      'Saving',
      (t) => _s401(t, '40.1_Edit-Profile_Saving', nickname: 'Aarav_K', canSave: true, saving: true),
    );
    testWidgets('Saved-Toast', (t) => _s401(t, '40.1_Edit-Profile_Saved-Toast', toast: EditProfileToast.saved));
  });

  group('42 Account Deletion parity', () {
    testWidgets('Default', (t) => _s42(t, '42_Account-Deletion_Default'));
    testWidgets('Checked', (t) => _s42(t, '42_Account-Deletion_Checked', checked: true));
    testWidgets('Pending-Payout', (t) => _s42(t, '42_Account-Deletion_Pending-Payout', checked: true, payout: true));
    testWidgets(
      'OTP-Reauth',
      (t) => _s42(t, '42_Account-Deletion_OTP-Reauth', checked: true, overlay: _otpSheet(deleting: false)),
    );
    testWidgets(
      'Deleting',
      (t) => _s42(t, '42_Account-Deletion_Deleting', checked: true, overlay: _otpSheet(deleting: true)),
    );
    testWidgets('Deleted', (t) async {
      await pumpFrame(
        t,
        Scaffold(
          resizeToAvoidBottomInset: false,
          body: DeletionDoneView(deleteAt: DateTime(2026, 10, 24), busy: false, onOk: _noop),
        ),
      );
      await expectParity(t, '42_Account-Deletion_Deleted');
    });
  });
}
