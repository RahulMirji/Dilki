@Tags(['parity'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/features/match/quick_match/quick_match_view.dart' show DilkiSwitch;
import 'package:dilki_mobile/features/onboarding/gender/data/gender_api.dart' show Gender;
import 'package:dilki_mobile/features/onboarding/gender/gender_view.dart';
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_controller.dart' show nicknameLength;
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_view.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/features/verification/video/video_view.dart';
import 'package:dilki_mobile/features/welcome/language_sheet.dart';
import 'package:dilki_mobile/features/welcome/splash_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/inputs/otp_field.dart';
import 'package:dilki_mobile/shared/widgets/inputs/phone_field.dart';
import 'package:dilki_mobile/shared/widgets/media/crop_view.dart';
import 'package:dilki_mobile/shared/widgets/pickers/date_picker_sheet.dart';
import 'package:dilki_mobile/shared/widgets/pickers/photo_source_sheet.dart';
import 'package:dilki_mobile/shared/widgets/selection/checkbox.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

// 00 Components: the three component sheets (`_gen/components.py`). Test-only galleries that
// compose the real shared widgets at the sheet's coordinates. The sheet titles, headings and
// captions are the design's annotation (sample copy lives only here).

void _noop() {}

/// A focus node that reports focus without owning it, so one gallery can show several
/// focused fields (the sheet draws three focused inputs; the platform allows one).
class _ShownFocus extends FocusNode {
  @override
  bool get hasFocus => true;
}

/// Text on a baseline (`t1()` of the generator): [x] is the left edge, [base] the baseline.
Widget _t(double x, double base, String s, FStyle style, {Color? color}) => Positioned(
  left: x,
  top: base - 30,
  child: BaselineBox(
    baseline: 30,
    style: style,
    child: FText(s, style: style, color: color, maxLines: 1),
  ),
);

Widget _heading(double x, double y, String s) => _t(x, y, s, AppText.h3);

Widget _caption(double x, double y, String s) => _t(x, y, s, AppText.caption);

Widget _at(double x, double y, Widget child, {double? width, double? height}) =>
    Positioned(left: x, top: y, width: width, height: height, child: child);

Widget _sheet(Size size, List<Widget> children) => Scaffold(
  resizeToAvoidBottomInset: false,
  backgroundColor: AppColors.cream,
  body: SizedBox(
    width: size.width,
    height: size.height,
    child: Stack(clipBehavior: Clip.hardEdge, children: children),
  ),
);

Future<void> _expect(
  WidgetTester t,
  String sheet,
  Size size,
  List<Widget> children, {
  List<Rect> masks = const [],
}) async {
  await pumpFrame(t, _sheet(size, children), size: size, deviceInsets: false);
  await expectParity(t, '00_Components_$sheet', masks: masks, deviceChrome: false);
}

// ---------------------------------------------------------------- Buttons, inputs, OTP

TextEditingController _text(String value) => TextEditingController(text: value);

Widget _input({
  required String hint,
  String value = '',
  DilkiInputLook look = DilkiInputLook.normal,
  bool focused = false,
}) {
  return SizedBox(
    width: 342,
    child: DilkiTextInput(
      controller: _text(value),
      focusNode: focused ? _ShownFocus() : FocusNode(),
      hint: hint,
      semanticLabel: hint,
      look: look,
    ),
  );
}

Widget _phone({String value = '', bool focused = false, InputVisualState state = InputVisualState.normal}) => SizedBox(
  width: 342,
  child: PhoneField(
    isoCode: 'IN',
    dialCode: '91',
    controller: _text(value),
    focusNode: focused ? _ShownFocus() : FocusNode(),
    hint: '98765 43210',
    countrySemanticLabel: 'Country',
    fieldSemanticLabel: 'Phone',
    state: state,
  ),
);

Widget _otp(String digits, {bool focused = false, OtpFieldState state = OtpFieldState.normal}) => SizedBox(
  width: 340,
  child: OtpField(
    length: 6,
    controller: _text(digits),
    focusNode: focused ? _ShownFocus() : FocusNode(),
    state: state,
    semanticLabel: 'Code',
  ),
);

Widget _button(double x, double y, DilkiButtonKind kind, {bool disabled = false, bool loading = false}) => _at(
  x,
  y,
  SizedBox(
    width: 230,
    child: DilkiButton(label: 'Continue', kind: kind, loading: loading, onPressed: disabled ? null : _noop),
  ),
);

List<Widget> _buttonsInputsOtp() {
  const states = ['Default', 'Pressed', 'Disabled', 'Loading'];
  const variants = ['Primary', 'Primary (Coral, emotional)', 'Secondary', 'Ghost', 'Destructive'];
  const kinds = [
    DilkiButtonKind.primary,
    DilkiButtonKind.coral,
    DilkiButtonKind.secondary,
    DilkiButtonKind.ghost,
    DilkiButtonKind.destructive,
  ];
  final out = <Widget>[
    _t(40, 64, 'Buttons, inputs, OTP', AppText.h1),
    _caption(40, 90, 'One canonical definition per component. Variants, not copies. H56, radius 16, Button 16/700.'),
    _heading(40, 140, 'Button'),
  ];
  for (var c = 0; c < 4; c++) {
    out.add(_caption(220 + c * 250.0, 172, states[c]));
  }
  for (var r = 0; r < 5; r++) {
    final y = 184 + r * 76.0;
    out.add(_t(40, y + 33, variants[r], AppText.label));
    for (var c = 0; c < 4; c++) {
      final x = 220 + c * 250.0;
      final kind = kinds[r];
      if (c == 1) {
        // The sheet's pressed column: primary is the real pressed state (a held pointer, see the
        // test body); the others are the generator's overlays (Navy 10% / Blue Tint, radius 16).
        final overlayUnder = kind == DilkiButtonKind.secondary || kind == DilkiButtonKind.ghost;
        final overlayOver = kind == DilkiButtonKind.coral || kind == DilkiButtonKind.destructive;
        if (overlayUnder) {
          out.add(
            _at(
              x,
              y,
              Container(
                height: 56,
                decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(16)),
              ),
              width: 230,
            ),
          );
        }
        out.add(_button(x, y, kind));
        if (overlayOver) {
          out.add(
            _at(
              x,
              y,
              Container(
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              width: 230,
            ),
          );
        }
        continue;
      }
      out.add(_button(x, y, kind, disabled: c == 2, loading: c == 3));
    }
  }

  out.add(_heading(40, 604, 'Input'));
  final inputs = <(String, Widget)>[
    ('Empty', _input(hint: 'Your nickname')),
    ('Focused', _input(hint: 'Your nickname', value: 'Aarav', focused: true)),
    ('Filled', _input(hint: 'Your nickname', value: 'Aarav_22')),
    ('Error', _input(hint: 'Your nickname', value: 'Aarav 98765', look: DilkiInputLook.error)),
    ('Disabled', _input(hint: 'Your nickname', value: '12 / 03 / 1998', look: DilkiInputLook.disabled)),
  ];
  for (var i = 0; i < inputs.length; i++) {
    final x = 40 + (i % 3) * 400.0;
    final yy = 628 + (i ~/ 3) * 120.0;
    out
      ..add(_caption(x, yy + 14, inputs[i].$1))
      ..add(_at(x, yy + 24, inputs[i].$2));
    if (inputs[i].$1 == 'Error') {
      out.add(
        _at(x, yy + 88, const SizedBox(width: 342, child: InlineMessage(message: "That number doesn't look right."))),
      );
    }
  }

  out
    ..add(_heading(40, 888, 'Phone input'))
    ..add(_at(40, 912, _phone()))
    ..add(_at(440, 912, _phone(value: '98765 43210', focused: true)))
    ..add(_at(840, 912, _phone(value: '98765 4321', state: InputVisualState.error)))
    ..add(_heading(40, 1018, 'OTP field (box 50x56, radius 14, gap 8)'));
  final otps = <(String, Widget)>[
    ('Empty', _otp('', focused: true)),
    ('Focused / partly filled', _otp('482', focused: true)),
    ('Filled', _otp('482913')),
    ('Error', _otp('482193', state: OtpFieldState.error)),
    ('Disabled (lockout)', _otp('', state: OtpFieldState.disabled)),
  ];
  for (var i = 0; i < otps.length; i++) {
    final x = 15 + (i % 3) * 400.0;
    final yy = 1034 + (i ~/ 3) * 100.0;
    out
      ..add(_caption(x + 25, yy + 14, otps[i].$1))
      ..add(_at(x + 25, yy + 24, otps[i].$2));
  }
  return out;
}

// ---------------------------------------------------------------- Cards, selection, controls

final _photo = MemoryImage(File('test/fixtures/hosts/priya.jpg').readAsBytesSync());

/// `check_badge()`: Blue circle 24 with a White check.
Widget _badge() => Container(
  width: 24,
  height: 24,
  alignment: Alignment.center,
  decoration: const BoxDecoration(color: AppColors.blue, shape: BoxShape.circle),
  child: const LucideIcon(LucideGlyph.check, size: 14, color: AppColors.white),
);

/// `icon_box()`: a rounded square holding a glyph.
Widget _iconBox(double size, double radius, Color bg, LucideGlyph glyph, Color color, double glyphSize) => Container(
  width: size,
  height: size,
  alignment: Alignment.center,
  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(radius)),
  child: LucideIcon(glyph, size: glyphSize, color: color),
);

/// The selectable card of 04 (`gender_card()`, 165 x 168). No shared widget draws this tile
/// (04 uses OptionCard rows), so the gallery composes it from Glass, FText and the icon.
Widget _selectableCard(String label, LucideGlyph glyph, String state) {
  final selected = state == 'selected';
  final disabled = state == 'disabled';
  final Widget surface = selected
      ? Container(
          decoration: BoxDecoration(
            color: AppColors.blueTint,
            border: Border.all(color: AppColors.blue, width: 2),
            borderRadius: BorderRadius.circular(20),
          ),
        )
      : disabled
      ? Container(
          decoration: BoxDecoration(
            color: AppColors.cardBorder,
            border: Border.all(color: AppColors.cardBorder),
            borderRadius: BorderRadius.circular(20),
          ),
        )
      : const Glass(radius: 20);
  final glyphColor = selected ? AppColors.blue : (disabled ? AppColors.disabledText : AppColors.navy);
  return SizedBox(
    width: 165,
    height: 168,
    child: Stack(
      children: [
        Positioned.fill(child: surface),
        if (selected) Positioned(left: 125, top: 16, child: _badge()),
        Positioned(
          left: 16,
          top: 16,
          child: _iconBox(
            56,
            16,
            selected || disabled ? AppColors.white : AppColors.creamSurface,
            glyph,
            glyphColor,
            32,
          ),
        ),
        _t(16, 16 + 56 + 16 + 19, label, AppText.h4, color: disabled ? AppColors.disabledText : AppColors.navy),
      ],
    ),
  );
}

/// The role card of 05 (`role_card()`, 342 x 120, check badge instead of OptionCard's radio).
Widget _roleCard(String title, String desc, LucideGlyph glyph, bool selected) => SizedBox(
  width: 342,
  height: 120,
  child: Stack(
    children: [
      Positioned.fill(
        child: selected
            ? Container(
                decoration: BoxDecoration(
                  color: AppColors.blueTint,
                  border: Border.all(color: AppColors.blue, width: 2),
                  borderRadius: BorderRadius.circular(20),
                ),
              )
            : const Glass(radius: 20),
      ),
      if (selected) Positioned(left: 302, top: 16, child: _badge()),
      Positioned(
        left: 16,
        top: 16,
        child: _iconBox(48, 12, selected ? AppColors.white : AppColors.blueTint, glyph, AppColors.blue, 24),
      ),
      Positioned(left: 80, top: 16, width: 210, child: FText(title, style: AppText.h4)),
      Positioned(left: 80, top: 46, width: 222, child: FText(desc, style: AppText.body)),
    ],
  ),
);

/// `switch()` at its large size (64 x 36), which DilkiSwitch (52 x 32) does not draw.
class _LargeSwitch extends StatelessWidget {
  const _LargeSwitch({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: 64, height: 36, child: CustomPaint(painter: _LargeSwitchPainter(on)));
}

class _LargeSwitchPainter extends CustomPainter {
  const _LargeSwitchPainter(this.on);

  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)),
      Paint()..color = on ? AppColors.success : AppColors.disabledButton,
    );
    final knob = RRect.fromRectAndRadius(
      Rect.fromCircle(center: Offset(on ? 64 - 3 - 15.0 : 3 + 15.0, 18), radius: 15),
      const Radius.circular(15),
    );
    paintSvgShadow(canvas, knob, AppShadows.small);
    canvas.drawRRect(knob, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_LargeSwitchPainter old) => old.on != on;
}

/// `slider()`: 4 px track, fill, 24 px White thumb with a 2 px rim and `sh-sm`. No shared
/// widget draws a slider yet (the rates slider belongs to a later screen).
class _SliderSpecimen extends StatelessWidget {
  const _SliderSpecimen({required this.fraction, this.locked = false});

  final double fraction;
  final bool locked;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: 300, height: 24, child: CustomPaint(painter: _SliderPainter(fraction, locked)));
}

class _SliderPainter extends CustomPainter {
  const _SliderPainter(this.fraction, this.locked);

  final double fraction;
  final bool locked;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = locked ? AppColors.disabledButton : AppColors.blue;
    final fx = size.width * fraction;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 10, size.width, 4), const Radius.circular(2)),
      Paint()..color = AppColors.border,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 10, fx.roundToDouble(), 4), const Radius.circular(2)),
      Paint()..color = fill,
    );
    final thumb = RRect.fromRectAndRadius(
      Rect.fromCircle(center: Offset(fx.roundToDouble(), 12), radius: 11),
      const Radius.circular(11),
    );
    paintSvgShadow(canvas, thumb, AppShadows.small);
    canvas.drawRRect(thumb, Paint()..color = AppColors.white);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCircle(center: Offset(fx.roundToDouble(), 12), radius: 10),
        const Radius.circular(10),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = fill,
    );
  }

  @override
  bool shouldRepaint(_SliderPainter old) => old.fraction != fraction || old.locked != locked;
}

/// The pressed chip of the sheet (`chip(..., 'pressed')`): flat Blue Pressed, White label.
/// DilkiChip has no pressed state (it is the 1-frame hold of a tap).
Widget _pressedChip(String label, double width) => Container(
  width: width,
  height: 40,
  decoration: BoxDecoration(color: AppColors.bluePressed, borderRadius: BorderRadius.circular(20)),
  child: Stack(
    children: [
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        child: BaselineBox(
          baseline: 25,
          style: AppText.label,
          child: FText(label, style: AppText.label, color: AppColors.white, align: TextAlign.center, maxLines: 1),
        ),
      ),
    ],
  ),
);

List<Widget> _cardsSelectionControls() {
  final out = <Widget>[
    _t(40, 64, 'Cards, selection and controls', AppText.h1),
    _heading(40, 130, 'Card'),
    _at(
      40,
      150,
      Glass(
        radius: 20,
        child: Stack(
          children: [
            _t(16, 36, 'Card title', AppText.h4),
            _t(16, 64, 'White, border #EEF1F5, radius 16, padding 16', AppText.notice),
          ],
        ),
      ),
      width: 342,
      height: 96,
    ),
    _at(
      400,
      150,
      Glass(
        radius: 20,
        child: Stack(children: [_t(16, 36, 'Feature card', AppText.h4), _t(16, 64, 'Radius 20', AppText.notice)]),
      ),
      width: 342,
      height: 96,
    ),
    _heading(40, 300, 'Selectable card (04 / 05 / 07)'),
    _at(40, 320, _selectableCard('Male', LucideGlyph.mars, 'unselected')),
    _at(220, 320, _selectableCard('Female', LucideGlyph.venus, 'selected')),
    _at(400, 320, _selectableCard('Male', LucideGlyph.mars, 'disabled')),
    _at(584, 320, _roleCard('Explore as User', 'Talk to hosts and enjoy conversations.', LucideGlyph.users, false)),
    _at(
      584,
      456,
      _roleCard('Become a Host & Earn', 'Get verified and earn from your conversations.', LucideGlyph.badgeCheck, true),
    ),
    _heading(40, 620, 'Checkbox'),
  ];
  const checks = ['Unchecked', 'Checked', 'Locked', 'Unlocked highlight'];
  for (var i = 0; i < 4; i++) {
    final x = 52 + i * 150.0;
    out
      ..add(
        _at(
          x - 12,
          648,
          DilkiCheckbox(
            checked: i == 1,
            onChanged: i == 2 ? null : (_) {},
            locked: i == 2,
            highlight: i == 3,
            semanticLabel: checks[i],
          ),
        ),
      )
      ..add(_caption(x - 12, 728, checks[i]));
  }
  out.add(_heading(660, 620, 'Switch'));
  const switches = ['Off', 'On', 'Disabled', 'Master off', 'Master on'];
  for (var i = 0; i < 5; i++) {
    final x = 660 + i * 110.0;
    final Widget sw = switch (i) {
      0 => DilkiSwitch(on: false, label: 'Off', onChanged: (_) {}),
      1 => DilkiSwitch(on: true, label: 'On', onChanged: (_) {}),
      2 => Opacity(opacity: 0.45, child: const DilkiSwitch(on: true, label: 'Disabled', onChanged: null)),
      3 => const _LargeSwitch(on: false),
      _ => const _LargeSwitch(on: true),
    };
    out
      ..add(_at(x, 660, sw))
      ..add(_caption(x, 728, switches[i]));
  }
  out
    ..add(_heading(40, 780, 'Slider (rates)'))
    ..add(_at(52, 818, const _SliderSpecimen(fraction: 0.2)))
    ..add(_caption(40, 870, 'Default'))
    ..add(_at(452, 818, const _SliderSpecimen(fraction: 0.33, locked: true)))
    ..add(_caption(440, 870, 'Locked'))
    ..add(_heading(860, 780, 'Countdown'))
    ..add(_t(860, 835, 'Resend code in 00:42', AppText.notice))
    ..add(_t(860, 865, '00:15', AppText.label))
    ..add(_heading(40, 920, 'Multi-select chip (H40, pill)'));
  const chipX = [40.0, 146.0, 268.0, 398.0];
  const chipW = [66.0, 82.0, 90.0, 70.0];
  const chipLabel = ['Hindi', 'English', 'Kannada', 'Tamil'];
  const chipCaption = ['Selected', 'Unselected', 'Pressed', 'Disabled'];
  for (var i = 0; i < 4; i++) {
    final Widget chip = i == 2
        ? _at(chipX[i], 944, _pressedChip(chipLabel[i], chipW[i]))
        : _at(
            chipX[i],
            940,
            DilkiChip(
              label: chipLabel[i],
              state: switch (i) {
                0 => DilkiChipState.selected,
                1 => DilkiChipState.unselected,
                _ => DilkiChipState.disabled,
              },
              onTap: _noop,
            ),
            width: chipW[i],
          );
    out
      ..add(chip)
      ..add(_caption(chipX[i], 1006, chipCaption[i]));
  }
  out.add(_heading(660, 920, 'Avatar 40 / 48 / 56 / 72 + fallback'));
  var ax = 680.0;
  for (final d in [40.0, 48.0, 56.0, 72.0]) {
    out.add(_at(ax, 980 - d / 2, DilkiAvatar(size: d, image: _photo)));
    ax += d + 24;
  }
  out
    ..add(_at(ax, 980 - 36, const DilkiAvatar(size: 72, initial: 'A')))
    ..add(_at(ax + 96, 980 - 36, const DilkiAvatar(size: 72)))
    ..add(_caption(ax, 1036, 'Fallback: initial / no name'))
    ..add(_heading(40, 1080, 'PersistentBanner'));
  const banners = [
    (BannerVariant.info, 'Our Host Terms have been updated'),
    (BannerVariant.clock, 'Host verification in progress'),
    (BannerVariant.offline, "You're offline. Check your connection and try again."),
    (BannerVariant.warning, 'Diamonds and earnings are lost when your account is deleted.'),
    (BannerVariant.error, "We couldn't connect right now. Try again in a moment."),
    (BannerVariant.lock, 'Gender cannot be altered once confirmed.'),
  ];
  for (var i = 0; i < banners.length; i++) {
    out.add(
      _at(
        40 + (i % 3) * 400.0,
        1104 + (i ~/ 3) * 76.0,
        PersistentBanner(message: banners[i].$2, variant: banners[i].$1),
        width: 342,
      ),
    );
  }
  out
    ..add(_heading(40, 1280, 'Toast'))
    ..add(_at(40, 1304, const DilkiToast(message: 'Saved'), width: 342))
    ..add(_at(440, 1304, const DilkiToast(message: 'Code sent again'), width: 342))
    ..add(_heading(816, 1280, 'Diamond glyph (owner: Girish)'))
    ..add(_at(816, 1310, const LucideIcon(LucideGlyph.gem, size: 24, color: AppColors.blue)))
    ..add(_t(848, 1330, '480', AppText.h2));
  return out;
}

// ---------------------------------------------------------------- Sheets, dialogs, pickers, camera

final _options = ProfileOptions.fromJson(jsonDecode(File('test/fixtures/profile/options.json').readAsStringSync()));
final _rohan = MemoryImage(File('test/fixtures/photos/rohan.jpg').readAsBytesSync());
final _today = DateTime(2026, 10, 21);
final _en = lookupAppLocalizations(const Locale('en'));

/// The sheet draws each frame as a nested 390 x 844 SVG in a 292 x 633 box: the frame scaled
/// by 292 / 390, centered vertically.
const _nestedScale = 292 / 390;
const _nestedBox = Size(292, 633);
const _nestedOffsetY = (633 - 844 * _nestedScale) / 2;

/// A frame (390 x 844, with the phone's insets) scaled into its box, as the sheet shows it.
Widget _nested(double x, double y, String label, Widget frame) => Positioned(
  left: x,
  top: y,
  width: _nestedBox.width,
  height: _nestedBox.height,
  child: ClipRect(
    child: FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 390,
        height: 844,
        child: Builder(
          builder: (context) {
            const insets = EdgeInsets.only(top: 47, bottom: 34);
            return MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(size: const Size(390, 844), padding: insets, viewPadding: insets, viewInsets: EdgeInsets.zero),
              child: Scaffold(resizeToAvoidBottomInset: false, body: frame),
            );
          },
        ),
      ),
    ),
  ),
);

/// The status bar glyphs and home indicator of a nested frame (the OS draws its own), in sheet px.
List<Rect> _nestedChrome(double x, double y) => [
  for (final r in const [
    Rect.fromLTWH(30, 12, 60, 26),
    Rect.fromLTWH(284, 10, 82, 26),
    Rect.fromLTWH(120, 820, 150, 16),
  ])
    Rect.fromLTWH(
      x + r.left * _nestedScale,
      y + _nestedOffsetY + r.top * _nestedScale,
      r.width * _nestedScale,
      r.height * _nestedScale,
    ),
];

Widget _withScrim(Widget screen, Widget overlay, {bool sheet = false}) => Stack(
  fit: StackFit.expand,
  children: [
    screen,
    ColoredBox(color: AppColors.scrim),
    if (sheet) Align(alignment: Alignment.bottomCenter, child: overlay) else overlay,
  ],
);

/// The 06 form behind the date and photo sheets: the Date-Picker and Photo-Sheet frames of 06.
Widget _profileForm({required bool photo, required bool datePickerOpen}) {
  const nickname = 'Aarav_22';
  return BasicProfileView(
    host: false,
    banner: null,
    avatar: ProfileAvatarUi(
      photo: photo ? _rohan : null,
      initial: photo ? null : 'A',
      uploading: false,
      rejected: false,
      accepted: photo,
    ),
    onPhoto: _noop,
    nicknameController: TextEditingController(text: nickname),
    nicknameFocus: FocusNode(),
    nicknameKey: GlobalKey(),
    nicknameCount: nicknameLength(nickname),
    nicknameMax: _options.nicknameMaxLength,
    nicknameError: null,
    dateOfBirth: null,
    age: null,
    minAge: _options.minAge,
    datePickerOpen: datePickerOpen,
    stateName: null,
    statePickerOpen: false,
    languages: _options.languages,
    selectedLanguages: const [],
    languagesMin: _options.languagesMin,
    languagesMax: _options.languagesMax,
    referralAvailable: true,
    referralOpen: false,
    referralController: TextEditingController(),
    referralFocus: FocusNode(),
    referralKey: GlobalKey(),
    referralInvalid: false,
    scrollController: ScrollController(),
    button: ButtonUi.disabled,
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

List<Widget> _overlays(ui.Image crop) {
  final feed = Image.memory(File('test/fixtures/verification/camera_ready.png').readAsBytesSync(), fit: BoxFit.cover);
  final frames = <(String, Widget)>[
    (
      'BottomSheet (Language, 01.1)',
      _withScrim(
        SplashView(
          phase: SplashPhase.ready,
          languageLabel: _en.languageNativeName,
          onGetStarted: _noop,
          onLanguage: _noop,
          onTerms: _noop,
          onPrivacy: _noop,
        ),
        LanguageSheetView(title: _en.languageSheetTitle, current: const Locale('en'), onSelect: (_) {}),
        sheet: true,
      ),
    ),
    (
      'Dialog (04)',
      // The frame draws the dialog over the empty Cream canvas, not over 04.
      _withScrim(
        const ColoredBox(color: AppColors.cream),
        GenderConfirmDialog(gender: Gender.male, onConfirm: _noop, onGoBack: _noop),
      ),
    ),
    (
      'Date picker (06)',
      _withScrim(
        _profileForm(photo: true, datePickerOpen: true),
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
        sheet: true,
      ),
    ),
    (
      'Photo picker (06)',
      _withScrim(
        _profileForm(photo: false, datePickerOpen: false),
        PhotoSourceSheet(
          title: _en.profilePhotoSheetTitle,
          cameraLabel: _en.profileTakePhoto,
          galleryLabel: _en.profileChooseFromGallery,
          removeLabel: _en.profileRemovePhoto,
          onSelect: (_) {},
        ),
        sheet: true,
      ),
    ),
    (
      '1:1 crop (06, 40.1, 26)',
      CropView(
        image: crop,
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
    ),
    (
      'Camera viewfinder + progress ring (08)',
      VideoView(
        camera: feed,
        ring: 0.4,
        remaining: const Duration(seconds: 9),
        recording: true,
        playButton: false,
        banner: null,
        prompt: null,
        checks: null,
        actions: const VideoActionsCancel(),
        showBack: false,
        onBack: _noop,
        onStart: _noop,
        onCancel: _noop,
        onSubmit: _noop,
        onRetake: _noop,
        onTryAgain: _noop,
        script: const VideoScript(
          sentences: ['Hello, I want to host on Dilki.', 'I like meeting new people.', 'Today is a good day for me.'],
          current: 1,
        ),
        language: const ScriptLanguage(code: 'en', name: 'English', nativeName: 'English'),
      ),
    ),
  ];
  final out = <Widget>[_t(40, 64, 'BottomSheet, Dialog, pickers, camera', AppText.h1)];
  for (var i = 0; i < frames.length; i++) {
    final x = 40 + (i % 3) * 320.0;
    final y = 120 + (i ~/ 3) * 680.0;
    out
      ..add(_caption(x, y - 10, frames[i].$1))
      ..add(_nested(x, y, frames[i].$1, frames[i].$2));
  }
  return out;
}

void main() {
  group('00 Components', () {
    testWidgets('Sheets-Dialogs-Pickers-Camera', (t) async {
      const size = Size(1000, 1480);
      final bytes = File('test/fixtures/photos/crop_placeholder.png').readAsBytesSync();
      final crop = (await t.runAsync<ui.Image>(() => decodePhoto(bytes)))!;
      addTearDown(crop.dispose);
      await pumpFrame(t, _sheet(size, _overlays(crop)), size: size, deviceInsets: false);
      await expectParity(
        t,
        '00_Components_Sheets-Dialogs-Pickers-Camera',
        deviceChrome: false,
        masks: [for (var i = 0; i < 6; i++) ..._nestedChrome(40 + (i % 3) * 320.0, 120 + (i ~/ 3) * 680.0)],
      );
    });
    testWidgets('Cards-Selection-Controls', (t) {
      return _expect(t, 'Cards-Selection-Controls', const Size(1240, 1400), _cardsSelectionControls());
    });

    testWidgets('Buttons-Inputs-OTP', (t) async {
      const size = Size(1240, 1274);
      await pumpFrame(t, _sheet(size, _buttonsInputsOtp()), size: size, deviceInsets: false);
      // Hold a pointer on the primary button of the pressed column: the real pressed state.
      final hold = await t.startGesture(const Offset(220 + 250 + 115, 184 + 28));
      await t.pump(const Duration(milliseconds: 200));
      await expectParity(t, '00_Components_Buttons-Inputs-OTP', deviceChrome: false);
      await hold.up();
    });
  });
}
