@Tags(['parity'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/settings/data/my_profile.dart';
import 'package:frndu_mobile/features/settings/data/theme_choice.dart';
import 'package:frndu_mobile/features/settings/profile/settings_profile_controller.dart';
import 'package:frndu_mobile/features/settings/profile/settings_profile_view.dart';
import 'package:frndu_mobile/features/shell/app_shell_view.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';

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
}
