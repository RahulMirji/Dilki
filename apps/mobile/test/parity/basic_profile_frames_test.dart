@Tags(['parity'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_controller.dart';
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_view.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/layout/keyboard_scroll.dart';
import 'package:dilki_mobile/shared/widgets/media/crop_view.dart';
import 'package:dilki_mobile/shared/widgets/pickers/date_picker_sheet.dart';
import 'package:dilki_mobile/shared/widgets/pickers/photo_source_sheet.dart';
import 'package:dilki_mobile/shared/widgets/pickers/state_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../support/frame_harness.dart';

// Test fixtures (sample data lives only under test/): the options the mock API sends, the photos
// the frames show, and the values of each frame (`gen_06()` in _gen/screens_b.py).
final _options = ProfileOptions.fromJson(jsonDecode(File('test/fixtures/profile/options.json').readAsStringSync()));
final _rohan = MemoryImage(File('test/fixtures/photos/rohan.jpg').readAsBytesSync());
final _priya = MemoryImage(File('test/fixtures/photos/priya.jpg').readAsBytesSync());
final _today = DateTime(2026, 10, 21);
final _en = lookupAppLocalizations(const Locale('en'));

/// The scrolled frames (`S = 351` and the referral frames at 515) and the keyboard height.
const _scrolled = 351.0;
const _referralScrolled = 515.0;
const _keyboard = 291.0;

void _noop() {}

Widget _scaffold(Widget child) => Scaffold(resizeToAvoidBottomInset: false, body: child);

/// A sheet over its screen, as the modal route draws it: scrim, then the sheet at the bottom.
Widget _withSheet(Widget screen, Widget sheet) => Stack(
  fit: StackFit.expand,
  children: [
    screen,
    ColoredBox(color: AppColors.scrim),
    Align(alignment: Alignment.bottomCenter, child: sheet),
  ],
);

/// One filled-in form: what a person has entered in a frame.
class _Data {
  const _Data({
    this.nickname = '',
    this.dob,
    this.state,
    this.languages = const [],
    this.photo,
    this.photoState = _Photo.none,
  });

  final String nickname;
  final DateTime? dob;
  final String? state;
  final List<String> languages;
  final ImageProvider? photo;
  final _Photo photoState;

  _Data copyWith({
    String? nickname,
    DateTime? dob,
    List<String>? languages,
    _Photo? photoState,
    ImageProvider? photo,
  }) => _Data(
    nickname: nickname ?? this.nickname,
    dob: dob ?? this.dob,
    state: state,
    languages: languages ?? this.languages,
    photo: photo ?? this.photo,
    photoState: photoState ?? this.photoState,
  );
}

enum _Photo { none, uploading, accepted, rejected }

const _partly = _Data(nickname: 'Aarav_22');
final _full = _Data(
  nickname: 'Aarav_22',
  dob: DateTime(1998, 3, 12),
  state: 'KA',
  languages: const ['hi', 'en'],
  photo: _rohan,
  photoState: _Photo.accepted,
);
final _host = _Data(
  nickname: 'Priya',
  dob: DateTime(2002, 8, 4),
  state: 'MH',
  languages: const ['hi', 'en'],
  photo: _priya,
  photoState: _Photo.accepted,
);

class _Form {
  _Form(this.data, {String referral = ''}) {
    nickname.text = data.nickname;
    this.referral.text = referral;
  }

  final _Data data;
  final nickname = TextEditingController();
  final nicknameFocus = FocusNode();
  final nicknameKey = GlobalKey();
  final referral = TextEditingController();
  final referralFocus = FocusNode();
  final referralKey = GlobalKey();
  final scroll = ScrollController();

  Widget view({
    bool host = false,
    ProfileBanner? banner,
    ButtonUi button = ButtonUi.disabled,
    String? nicknameError,
    bool datePickerOpen = false,
    bool statePickerOpen = false,
    bool referralOpen = false,
    bool referralInvalid = false,
  }) {
    final d = data;
    final trimmed = d.nickname.trim();
    return BasicProfileView(
      host: host,
      banner: banner,
      avatar: ProfileAvatarUi(
        photo: d.photoState == _Photo.uploading || d.photoState == _Photo.accepted ? d.photo : null,
        initial: trimmed.isEmpty ? null : trimmed.characters.first.toUpperCase(),
        uploading: d.photoState == _Photo.uploading,
        rejected: d.photoState == _Photo.rejected,
        accepted: d.photoState == _Photo.accepted,
      ),
      onPhoto: _noop,
      nicknameController: nickname,
      nicknameFocus: nicknameFocus,
      nicknameKey: nicknameKey,
      nicknameCount: nicknameLength(d.nickname),
      nicknameMax: _options.nicknameMaxLength,
      nicknameError: nicknameError,
      dateOfBirth: d.dob == null ? null : _en.profileDobValue(d.dob!),
      age: d.dob == null ? null : ageOn(d.dob!, _today),
      minAge: _options.minAge,
      datePickerOpen: datePickerOpen,
      stateName: _options.stateByCode(d.state)?.name,
      statePickerOpen: statePickerOpen,
      languages: _options.languages,
      selectedLanguages: d.languages,
      languagesMin: _options.languagesMin,
      languagesMax: _options.languagesMax,
      referralAvailable: true,
      referralOpen: referralOpen,
      referralController: referral,
      referralFocus: referralFocus,
      referralKey: referralKey,
      referralInvalid: referralInvalid,
      scrollController: scroll,
      button: button,
      onBack: _noop,
      onSave: _noop,
      onNicknameChanged: (_) {},
      onDateOfBirth: _noop,
      onState: _noop,
      onLanguage: (_) {},
      onReferralToggle: _noop,
      onReferralChanged: (_) {},
    );
  }
}

/// Declared deviation (06 language chips, see the report of this screen): the generator sizes
/// each chip with its approximate width table (`tw()` in _gen/lib.py), the app with the real
/// glyphs of the names the API sends, so from the second chip of a row on the chips sit 1 to 4 px
/// off sideways and the text with them. Masked from the second chip of each row on (the first
/// chip of every row starts at x 24 in both and is compared), only where the form shows them:
/// the frame's chip rows are at 783 + 48 x row, 40 high, scrolled by [scroll], visible between
/// the TopBar and [viewportBottom].
List<Rect> _chipMasks(double scroll, {double viewportBottom = 714}) {
  // Left edge of each row's mask: just inside the first chip's right edge (frame or app).
  const firstChipEnds = [88.0, 98.0, 126.0, 85.0];
  final viewport = Rect.fromLTRB(0, 103, 390, viewportBottom);
  return [
    for (var row = 0; row < firstChipEnds.length; row++)
      Rect.fromLTRB(
        firstChipEnds[row],
        783 + 48.0 * row - scroll - 2,
        390,
        783 + 48.0 * row - scroll + 42,
      ).intersect(viewport),
  ].where((r) => r.width > 0 && r.height > 0).toList();
}

/// Pumps [f]'s [view], focuses a field, scrolls to [scroll] (or, with the keyboard, scrolls the
/// focused field where the frame shows it) and compares.
Future<void> _pump(
  WidgetTester tester,
  String frame,
  _Form f,
  Widget view, {
  FocusNode? focus,
  double scroll = 0,
  double keyboard = 0,
  GlobalKey? keyboardTarget,
  double keyboardGap = 0,
  List<Rect> masks = const [],
}) async {
  await pumpFrame(tester, _scaffold(view), keyboard: keyboard);
  if (focus != null) {
    focus.requestFocus();
    await tester.pump();
    await tester.pump();
  }
  if (keyboardTarget != null) {
    scrollTargetToTop(f.scroll, keyboardTarget, gap: keyboardGap, animate: false);
    await tester.pump();
  } else if (scroll > 0) {
    // With a banner the form starts under it; the frames keep the content where it was.
    final banner = find.byType(PersistentBanner);
    final shift = banner.evaluate().isEmpty ? 0.0 : tester.getSize(banner).height + 8;
    f.scroll.jumpTo(scroll + shift);
    await tester.pump();
  }
  await expectParity(tester, frame, masks: [if (keyboard > 0) keyboardMask, ...masks]);
}

void main() {
  // A shard can start with a filled profile before any MaterialApp is pumped.
  setUpAll(() => initializeDateFormatting('en'));

  group('06 Basic Profile', () {
    testWidgets('Empty', (t) async {
      final f = _Form(const _Data());
      await _pump(t, '06_Basic-Profile_Empty', f, f.view());
    });
    testWidgets('Partly-Filled', (t) async {
      final f = _Form(_partly);
      await _pump(t, '06_Basic-Profile_Partly-Filled', f, f.view());
    });
    testWidgets('Ready', (t) async {
      final f = _Form(_full);
      await _pump(
        t,
        '06_Basic-Profile_Ready',
        f,
        f.view(button: ButtonUi.enabled),
        scroll: _scrolled,
        masks: _chipMasks(_scrolled),
      );
    });
    testWidgets('Ready-Top', (t) async {
      final f = _Form(_full);
      await _pump(t, '06_Basic-Profile_Ready-Top', f, f.view(button: ButtonUi.enabled));
    });
    testWidgets('Photo-Sheet', (t) async {
      final f = _Form(_partly);
      await _pump(
        t,
        '06_Basic-Profile_Photo-Sheet',
        f,
        _withSheet(
          f.view(),
          PhotoSourceSheet(
            title: _en.profilePhotoSheetTitle,
            cameraLabel: _en.profileTakePhoto,
            galleryLabel: _en.profileChooseFromGallery,
            removeLabel: _en.profileRemovePhoto,
            onSelect: (_) {},
          ),
        ),
      );
    });
    testWidgets('Crop', (t) async {
      final bytes = File('test/fixtures/photos/crop_placeholder.png').readAsBytesSync();
      final image = (await t.runAsync<ui.Image>(() => decodePhoto(bytes)))!;
      addTearDown(image.dispose);
      await pumpFrame(
        t,
        CropView(
          image: image,
          labels: CropLabels(
            close: _en.profileClose,
            hint: _en.profileCropHint,
            usePhoto: _en.profileUsePhoto,
            chooseAnother: _en.profileChooseAnother,
            area: _en.profileCropArea,
          ),
          onClose: _noop,
          onChooseAnother: _noop,
          onUse: (_) {},
        ),
      );
      await expectParity(t, '06_Basic-Profile_Crop');
    });
    testWidgets('Avatar-Uploading', (t) async {
      final f = _Form(_partly.copyWith(photo: _rohan, photoState: _Photo.uploading));
      await _pump(t, '06_Basic-Profile_Avatar-Uploading', f, f.view());
    });
    testWidgets('Avatar-Rejected', (t) async {
      final f = _Form(_partly.copyWith(photoState: _Photo.rejected));
      await _pump(t, '06_Basic-Profile_Avatar-Rejected', f, f.view());
    });
    testWidgets('Nickname-Error', (t) async {
      final f = _Form(const _Data(nickname: 'Aarav 98765'));
      await _pump(t, '06_Basic-Profile_Nickname-Error', f, f.view(nicknameError: _en.profileNicknameRejected));
    });
    testWidgets('Nickname-At-Limit', (t) async {
      final f = _Form(const _Data(nickname: 'Aarav_the_storytelle'));
      await _pump(t, '06_Basic-Profile_Nickname-At-Limit', f, f.view(), focus: f.nicknameFocus);
    });
    testWidgets('Date-Picker', (t) async {
      final f = _Form(_partly.copyWith(photo: _rohan, photoState: _Photo.accepted));
      await _pump(
        t,
        '06_Basic-Profile_Date-Picker',
        f,
        _withSheet(
          f.view(datePickerOpen: true),
          DatePickerSheet(
            title: _en.profileDobLabel,
            doneLabel: _en.profileDatePickerDone,
            dayLabel: _en.profileDatePickerDay,
            monthLabel: _en.profileDatePickerMonth,
            yearLabel: _en.profileDatePickerYear,
            initial: DateTime(1998, 3, 12),
            first: DateTime(_today.year - _options.maxAge, _today.month, _today.day),
            last: _today,
            onDone: (_) {},
          ),
        ),
      );
    });
    testWidgets('State-Picker', (t) async {
      final f = _Form(_partly.copyWith(photo: _rohan, photoState: _Photo.accepted, dob: DateTime(1998, 3, 12)));
      await _pump(
        t,
        '06_Basic-Profile_State-Picker',
        f,
        _withSheet(
          f.view(statePickerOpen: true),
          StatePickerSheet(
            title: _en.profileStateSheetTitle,
            searchHint: _en.profileStateSearchHint,
            closeLabel: _en.profileClose,
            options: [for (final s in _options.states) PickerOption(id: s.code, label: s.name)],
            onSelect: (_) {},
            onClose: _noop,
          ),
        ),
      );
    });
    testWidgets('Date-Under-18', (t) async {
      final f = _Form(_full.copyWith(dob: DateTime(2010, 3, 12), languages: const ['hi']));
      await _pump(
        t,
        '06_Basic-Profile_Date-Under-18',
        f,
        f.view(button: ButtonUi.enabled),
        scroll: _scrolled,
        masks: _chipMasks(_scrolled),
      );
    });
    testWidgets('Languages-Limit', (t) async {
      final f = _Form(_full.copyWith(languages: const ['hi', 'en', 'kn', 'ta', 'mr']));
      await _pump(
        t,
        '06_Basic-Profile_Languages-Limit',
        f,
        f.view(button: ButtonUi.enabled),
        scroll: _scrolled,
        masks: _chipMasks(_scrolled),
      );
    });
    testWidgets('Referral-Expanded', (t) async {
      final f = _Form(_full);
      await _pump(
        t,
        '06_Basic-Profile_Referral-Expanded',
        f,
        f.view(button: ButtonUi.enabled, referralOpen: true),
        focus: f.referralFocus,
        scroll: _referralScrolled,
        masks: _chipMasks(_referralScrolled),
      );
    });
    testWidgets('Referral-Error', (t) async {
      final f = _Form(_full, referral: 'FRN12');
      await _pump(
        t,
        '06_Basic-Profile_Referral-Error',
        f,
        f.view(button: ButtonUi.enabled, referralOpen: true, referralInvalid: true),
        scroll: _referralScrolled,
        masks: _chipMasks(_referralScrolled),
      );
    });
    testWidgets('Keyboard-Nickname', (t) async {
      final f = _Form(const _Data(nickname: 'Aarav'));
      await _pump(
        t,
        '06_Basic-Profile_Keyboard-Nickname',
        f,
        f.view(),
        focus: f.nicknameFocus,
        keyboard: _keyboard,
        keyboardTarget: f.nicknameKey,
        keyboardGap: 48,
      );
    });
    testWidgets('Keyboard-Referral', (t) async {
      final f = _Form(_full, referral: 'FRN');
      await _pump(
        t,
        '06_Basic-Profile_Keyboard-Referral',
        f,
        f.view(button: ButtonUi.enabled, referralOpen: true),
        focus: f.referralFocus,
        keyboard: _keyboard,
        keyboardTarget: f.referralKey,
        keyboardGap: 165,
        // The frame scrolls the form to 775 with the keyboard; the form ends at 457 then.
        masks: _chipMasks(775, viewportBottom: 457),
      );
    });
    testWidgets('Saving', (t) async {
      final f = _Form(_full);
      await _pump(
        t,
        '06_Basic-Profile_Saving',
        f,
        f.view(button: ButtonUi.loading),
        scroll: _scrolled,
        masks: _chipMasks(_scrolled),
      );
    });
    testWidgets('Error', (t) async {
      final f = _Form(_full);
      await _pump(
        t,
        '06_Basic-Profile_Error',
        f,
        f.view(button: ButtonUi.enabled, banner: ProfileBanner.error),
        scroll: _scrolled,
        masks: _chipMasks(_scrolled),
      );
    });
    testWidgets('Offline', (t) async {
      final f = _Form(_full);
      await _pump(
        t,
        '06_Basic-Profile_Offline',
        f,
        f.view(banner: ProfileBanner.offline),
        scroll: _scrolled,
        masks: _chipMasks(_scrolled),
      );
    });
    testWidgets('Host-Empty', (t) async {
      final f = _Form(const _Data());
      await _pump(t, '06_Basic-Profile_Host-Empty', f, f.view(host: true));
    });
    testWidgets('Host-Ready', (t) async {
      final f = _Form(_host);
      await _pump(t, '06_Basic-Profile_Host-Ready', f, f.view(host: true, button: ButtonUi.enabled));
    });
    testWidgets('Host-Ready-Scrolled', (t) async {
      final f = _Form(_host);
      await _pump(
        t,
        '06_Basic-Profile_Host-Ready-Scrolled',
        f,
        f.view(host: true, button: ButtonUi.enabled),
        scroll: _scrolled,
        masks: _chipMasks(_scrolled),
      );
    });
  });
}
