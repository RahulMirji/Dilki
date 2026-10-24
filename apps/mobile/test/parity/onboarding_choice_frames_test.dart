@Tags(['parity'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:frndu_mobile/features/onboarding/gender/data/gender_api.dart';
import 'package:frndu_mobile/features/onboarding/gender/gender_view.dart';
import 'package:frndu_mobile/features/onboarding/gender/top_notice.dart';
import 'package:frndu_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:frndu_mobile/features/onboarding/permissions/permissions_view.dart';
import 'package:frndu_mobile/features/onboarding/role/data/role_api.dart';
import 'package:frndu_mobile/features/onboarding/role/role_view.dart';

import '../support/frame_harness.dart';

// 04 Gender, 05 Role Select and 12 Permissions Primer. These screens show no API data, so
// the states are built from the views' inputs only.

Widget _scaffold(Widget child) => Scaffold(resizeToAvoidBottomInset: false, body: child);

void _noop() {}

/// A dialog over its screen, as the route of `showFrnduDialog` draws it: scrim, then the
/// dialog centered on the screen.
Widget _withDialog(Widget screen, Widget dialog) =>
    Stack(fit: StackFit.expand, children: [screen, ColoredBox(color: AppColors.scrim), dialog]);

Widget _gender({Gender? selected, bool locked = false, TopNotice? notice, ButtonUi? button}) => GenderView(
  selected: selected,
  locked: locked,
  notice: notice,
  button: button ?? (selected == null ? ButtonUi.disabled : ButtonUi.enabled),
  onSelect: (_) {},
  onContinue: _noop,
);

Widget _role({IntendedRole? selected, bool failed = false, ButtonUi? button}) => RoleView(
  selected: selected,
  failed: failed,
  button: button ?? (selected == null ? ButtonUi.disabled : ButtonUi.enabled),
  onBack: _noop,
  onSelect: (_) {},
  onContinue: _noop,
);

Widget _permissions() => PermissionsView(sending: null, message: null, onGrant: _noop, onNotNow: _noop);

Future<void> _expect(WidgetTester t, String frame, Widget screen) async {
  await pumpFrame(t, _scaffold(screen));
  await expectParity(t, frame);
}

void main() {
  group('04 Gender', () {
    testWidgets('Nothing-Selected', (t) => _expect(t, '04_Gender_Nothing-Selected', _gender()));
    testWidgets('Male-Selected', (t) => _expect(t, '04_Gender_Male-Selected', _gender(selected: Gender.male)));
    testWidgets('Female-Selected', (t) => _expect(t, '04_Gender_Female-Selected', _gender(selected: Gender.female)));
    for (final gender in Gender.values) {
      final name = gender == Gender.male ? 'Male' : 'Female';
      testWidgets(
        'Confirm-$name-Dialog',
        (t) => _expect(
          t,
          '04_Gender_Confirm-$name-Dialog',
          _withDialog(
            _gender(selected: gender),
            GenderConfirmDialog(gender: gender, onConfirm: _noop, onGoBack: _noop),
          ),
        ),
      );
    }
    testWidgets(
      'Saving',
      (t) => _expect(t, '04_Gender_Saving', _gender(selected: Gender.female, button: ButtonUi.loading)),
    );
    testWidgets(
      'Locked-Re-entry',
      (t) => _expect(t, '04_Gender_Locked-Re-entry', _gender(selected: Gender.female, locked: true)),
    );
    testWidgets(
      'Error',
      (t) => _expect(t, '04_Gender_Error', _gender(selected: Gender.male, notice: TopNotice.error)),
    );
    testWidgets(
      'Offline',
      (t) => _expect(
        t,
        '04_Gender_Offline',
        _gender(selected: Gender.male, notice: TopNotice.offline, button: ButtonUi.disabled),
      ),
    );
  });

  group('05 Role Select', () {
    testWidgets('Nothing-Selected', (t) => _expect(t, '05_Role-Select_Nothing-Selected', _role()));
    testWidgets('User-Selected', (t) => _expect(t, '05_Role-Select_User-Selected', _role(selected: IntendedRole.user)));
    testWidgets('Host-Selected', (t) => _expect(t, '05_Role-Select_Host-Selected', _role(selected: IntendedRole.host)));
    testWidgets(
      'Loading',
      (t) => _expect(t, '05_Role-Select_Loading', _role(selected: IntendedRole.host, button: ButtonUi.loading)),
    );
    testWidgets(
      'Error',
      (t) => _expect(t, '05_Role-Select_Error', _role(selected: IntendedRole.host, failed: true)),
    );
  });

  group('12 Permissions Primer', () {
    testWidgets('Default', (t) => _expect(t, '12_Permissions-Primer_Default', _permissions()));
    for (final (permission, name) in [
      (AppPermission.camera, 'Camera'),
      (AppPermission.microphone, 'Microphone'),
      (AppPermission.notifications, 'Notifications'),
    ]) {
      testWidgets(
        'Dialog-$name-Off',
        (t) => _expect(
          t,
          '12_Permissions-Primer_Dialog-$name-Off',
          _withDialog(
            _permissions(),
            PermissionOffDialog(permission: permission, onOpenSettings: _noop, onNotNow: _noop),
          ),
        ),
      );
    }
  });
}
