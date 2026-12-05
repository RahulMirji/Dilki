import 'dart:io';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/onboarding/gender/top_notice.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/features/verification/languages/languages_view.dart';
import 'package:dilki_mobile/features/verification/method/method_view.dart';
import 'package:dilki_mobile/features/verification/video/positioning_guide.dart';
import 'package:dilki_mobile/features/verification/video/video_view.dart';
import 'package:dilki_mobile/shared/camera/camera_off_dialog.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

void _noop() {}

Future<void> _method(
  WidgetTester t,
  String frame, {
  bool selected = false,
  bool loading = false,
  TopNotice? notice,
}) async {
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: MethodView(
        loading: loading,
        selected: selected,
        notice: notice,
        canProceed: selected && !loading && notice == null,
        onBack: _noop,
        onSelect: _noop,
        onProceed: _noop,
      ),
    ),
  );
  await expectParity(t, frame);
}

/// The camera feed in the circle: test images of the frames' drawn face (the app shows the
/// live preview there).
Widget _feed(String name) =>
    Image.memory(File('test/fixtures/verification/$name.png').readAsBytesSync(), fit: BoxFit.cover);

Future<void> _video(
  WidgetTester t,
  String frame, {
  String? feed = 'camera_ready',
  double ring = 0,
  Duration? remaining = const Duration(seconds: 15),
  bool recording = false,
  bool play = false,
  VideoBanner? banner,
  VideoPrompt? prompt,
  ({VideoCheck? failing})? checks = (failing: null),
  VideoActions actions = const VideoActionsStart(enabled: true),
  bool back = true,
  bool dialog = false,
  bool micDialog = false,
  VideoScript? script,
  bool chip = false,
  bool chipChangeable = true,
  int? countdown,
  VideoLanguageSheet? sheet,
  bool setup = false,
  PositioningExample? example,
}) async {
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          VideoView(
            captureSetup: setup,
            positioningExample: example,
            onSkipGuide: script != null && example != null ? _noop : null,
            camera: feed == null ? null : _feed(feed),
            ring: ring,
            remaining: remaining,
            recording: recording,
            playButton: play,
            banner: banner,
            prompt: prompt,
            checks: checks,
            actions: actions,
            showBack: back,
            onBack: _noop,
            onStart: _noop,
            onCancel: _noop,
            onSubmit: _noop,
            onRetake: _noop,
            onTryAgain: _noop,
            script:
                script ??
                (actions is VideoActionsReview || actions is VideoActionsProgress || actions is VideoActionsTryAgain
                    ? const VideoScript(sentences: _script)
                    : null),
            language:
                chip ||
                    actions is VideoActionsReview ||
                    actions is VideoActionsProgress ||
                    actions is VideoActionsTryAgain
                ? _english
                : null,
            onChangeLanguage: chip && chipChangeable ? _noop : null,
            countdown: countdown,
            sheet: sheet,
          ),
          if (micDialog) ...[
            ColoredBox(color: AppColors.scrim),
            Center(
              child: DilkiDialog(
                icon: LucideGlyph.micOff,
                title: 'Microphone access is off',
                body: 'Turn it on in Settings so our team can hear you read the script.',
                actions: [
                  DilkiButton(label: 'Open Settings', onPressed: _noop),
                  DilkiButton(label: 'Not now', kind: DilkiButtonKind.ghost, onPressed: _noop),
                ],
              ),
            ),
          ],
          if (dialog) ...[
            ColoredBox(color: AppColors.scrim),
            Center(
              child: CameraOffDialog(onOpenSettings: _noop, onNotNow: _noop),
            ),
          ],
        ],
      ),
    ),
  );
  await expectParity(t, frame);
}

const _english = ScriptLanguage(code: 'en', name: 'English', nativeName: 'English');
const _hindi = ScriptLanguage(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी');

/// The sample script of the frames (`SCRIPT` in `_gen/screens_c.py`).
const _script = [
  'Hello, I am recording this video to verify my Dilki host account.',
  'I will treat everyone with respect and follow the community guidelines.',
  'My verification code is 7931. I am making this recording myself today.',
];

const _langs = [
  HostLanguage(code: 'hi', name: 'Hindi'),
  HostLanguage(code: 'en', name: 'English'),
  HostLanguage(code: 'kn', name: 'Kannada'),
  HostLanguage(code: 'ta', name: 'Tamil'),
  HostLanguage(code: 'te', name: 'Telugu'),
  HostLanguage(code: 'mr', name: 'Marathi'),
  HostLanguage(code: 'bn', name: 'Bengali'),
  HostLanguage(code: 'ml', name: 'Malayalam'),
  HostLanguage(code: 'gu', name: 'Gujarati'),
  HostLanguage(code: 'pa', name: 'Punjabi'),
  HostLanguage(code: 'ur', name: 'Urdu'),
  HostLanguage(code: 'or', name: 'Odia'),
  HostLanguage(code: 'as', name: 'Assamese'),
  HostLanguage(code: 'kok', name: 'Konkani'),
  HostLanguage(code: 'bho', name: 'Bhojpuri'),
  HostLanguage(code: 'raj', name: 'Rajasthani'),
];

Future<void> _languages(
  WidgetTester t,
  String frame, {
  LanguagesBody? body,
  List<String> selected = const ['hi', 'en', 'kn'],
  String query = '',
  TopNotice? notice,
  bool enabled = true,
  bool sheet = false,
  bool chips = true,
}) async {
  final search = TextEditingController(text: query);
  final focus = FocusNode();
  addTearDown(search.dispose);
  addTearDown(focus.dispose);
  final visible = [
    for (final l in _langs)
      if (query.isEmpty || l.name.toLowerCase().startsWith(query.toLowerCase())) l,
  ];
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.cream,
      body: Stack(
        fit: StackFit.expand,
        children: [
          LanguagesView(
            asSheet: sheet,
            body: body ?? LanguagesBodyList(visible: visible, selected: selected, max: 8),
            notice: notice,
            buttonEnabled: enabled,
            saving: false,
            search: search,
            searchFocus: focus,
            onSearch: (_) {},
            onToggle: (_) {},
            onRetry: _noop,
            onBack: _noop,
            onSave: _noop,
          ),
        ],
      ),
    ),
  );
  if (query.isNotEmpty) {
    await t.showKeyboard(find.byType(TextField));
    await t.pump();
  }
  // Same declared deviation as the 06 chips (test/parity/README.md): the generator places
  // chips with estimated text widths (tw()), the app with real glyphs, so from the second chip
  // of each row on they sit a few px off. Only the first chip column (x < 85) is compared.
  final chipTop = sheet ? 304.0 : 324.0;
  await expectParity(
    t,
    frame,
    masks: [
      if (chips) Rect.fromLTWH(85, chipTop - 4, 305, 52 * 5 + 8),
      // Loading / Load-Failed: the frame already draws "Pick up to 8" and "0 of 8"; the limit
      // only arrives with the list, so the app leaves both lines empty until then.
      if (body is LanguagesBodyLoading || body is LanguagesBodyFailed) ...[
        const Rect.fromLTWH(0, 175, 390, 24),
        const Rect.fromLTWH(0, 293, 390, 20),
      ],
    ],
  );
}

void main() {
  group('07 Verification Method', () {
    testWidgets('Unselected', (t) => _method(t, '07_Verification-Method_Unselected'));
    testWidgets('Selected', (t) => _method(t, '07_Verification-Method_Selected', selected: true));
    testWidgets('Preselected-Variant', (t) => _method(t, '07_Verification-Method_Preselected-Variant', selected: true));
    testWidgets('Loading', (t) => _method(t, '07_Verification-Method_Loading', loading: true));
    testWidgets(
      'Offline',
      (t) => _method(t, '07_Verification-Method_Offline', selected: true, notice: TopNotice.offline),
    );
  });

  group('08 Video Verification', () {
    const read = VideoScript(sentences: _script);
    const reading = VideoScript(sentences: _script, current: 1);
    const guideScript = VideoScript(
      sentences: [
        'Hello, I am recording this video to verify my Dilki host account.',
        'I will treat everyone with respect and follow the community guidelines.',
        'My verification code is 7931. I am making this recording myself today.',
      ],
    );
    for (final example in PositioningExample.values) {
      testWidgets(
        'Positioning-${example.name}',
        (t) => _video(t, '08_Positioning_${example.name}', script: guideScript, chip: true, example: example),
      );
    }
    testWidgets(
      'Positioning-language-entry',
      (t) => _video(
        t,
        '08_Positioning_Language-Entry',
        setup: true,
        example: PositioningExample.correct,
        feed: null,
        remaining: null,
        checks: null,
        actions: const VideoActionsStart(enabled: false),
        sheet: VideoLanguageSheet(
          languages: const [_english, _hindi],
          selected: 'en',
          onSelect: (_) {},
          onContinue: _noop,
          onDismiss: null,
        ),
      ),
    );
    testWidgets(
      'Language-Sheet',
      (t) => _video(
        t,
        '08_Video-Verification_Language-Sheet',
        feed: null,
        remaining: null,
        checks: null,
        actions: const VideoActionsStart(enabled: false),
        sheet: VideoLanguageSheet(
          languages: const [_hindi, _english],
          selected: 'en',
          onSelect: (_) {},
          onContinue: _noop,
          onDismiss: null,
        ),
      ),
    );
    testWidgets('Ready', (t) => _video(t, '08_Video-Verification_Ready', script: read, chip: true));
    testWidgets(
      'Precheck-Low-Light',
      (t) => _video(
        t,
        '08_Video-Verification_Precheck-Low-Light',
        feed: 'camera_low_light',
        banner: VideoBanner.lowLight,
        actions: const VideoActionsStart(enabled: false),
        script: read,
        chip: true,
      ),
    );
    testWidgets(
      'Precheck-Face-Off-Centre',
      (t) => _video(
        t,
        '08_Video-Verification_Precheck-Face-Off-Centre',
        feed: 'camera_off_centre',
        banner: VideoBanner.offCentre,
        actions: const VideoActionsStart(enabled: false),
        script: read,
        chip: true,
      ),
    );
    testWidgets(
      'Countdown',
      (t) => _video(
        t,
        '08_Video-Verification_Countdown',
        actions: const VideoActionsCancel(),
        back: false,
        script: read,
        chip: true,
        chipChangeable: false,
        countdown: 3,
      ),
    );
    testWidgets(
      'Recording',
      (t) => _video(
        t,
        '08_Video-Verification_Recording',
        ring: 0.4,
        remaining: const Duration(seconds: 9),
        recording: true,
        actions: const VideoActionsCancel(),
        back: false,
        script: reading,
        chip: true,
        chipChangeable: false,
      ),
    );
    testWidgets(
      'Review',
      (t) => _video(
        t,
        '08_Video-Verification_Review',
        ring: 1,
        play: true,
        prompt: const VideoPrompt(text: 'All done. Check your video.', step: 3, count: 3),
        checks: null,
        actions: const VideoActionsReview(),
      ),
    );
    testWidgets(
      'Face-Lost',
      (t) => _video(
        t,
        '08_Video-Verification_Face-Lost',
        feed: 'camera_no_face',
        banner: VideoBanner.faceLost,
        script: read,
        chip: true,
      ),
    );
    testWidgets(
      'Uploading',
      (t) => _video(
        t,
        '08_Video-Verification_Uploading',
        ring: 1,
        prompt: const VideoPrompt(text: 'Sending your video…', step: 3, count: 3),
        checks: null,
        actions: const VideoActionsProgress(0.6),
        back: false,
      ),
    );
    testWidgets(
      'Upload-Failed',
      (t) => _video(
        t,
        '08_Video-Verification_Upload-Failed',
        ring: 1,
        banner: VideoBanner.uploadPaused,
        checks: null,
        actions: const VideoActionsTryAgain(),
      ),
    );
    testWidgets(
      'Permission-Denied',
      (t) => _video(
        t,
        '08_Video-Verification_Permission-Denied',
        feed: null,
        remaining: null,
        checks: null,
        actions: const VideoActionsStart(enabled: false),
        dialog: true,
      ),
    );
    testWidgets(
      'Permission-Denied-Mic',
      (t) => _video(
        t,
        '08_Video-Verification_Permission-Denied-Mic',
        feed: null,
        remaining: null,
        checks: null,
        actions: const VideoActionsStart(enabled: false),
        micDialog: true,
      ),
    );
    testWidgets(
      'Daily-Limit',
      (t) => _video(
        t,
        '08_Video-Verification_Daily-Limit',
        feed: null,
        remaining: null,
        banner: VideoBanner.dailyLimit,
        checks: null,
        actions: const VideoActionsStart(enabled: false),
      ),
    );
    testWidgets(
      'Offline',
      (t) => _video(
        t,
        '08_Video-Verification_Offline',
        banner: VideoBanner.offline,
        actions: const VideoActionsStart(enabled: false),
        script: read,
        chip: true,
      ),
    );
  });

  group('09A Host Languages', () {
    testWidgets('Prefilled', (t) => _languages(t, '09A_Host-Languages_Prefilled'));
    testWidgets(
      'None-Selected',
      (t) => _languages(t, '09A_Host-Languages_None-Selected', selected: const [], enabled: false),
    );
    testWidgets(
      'Limit-Reached',
      (t) => _languages(
        t,
        '09A_Host-Languages_Limit-Reached',
        selected: const ['hi', 'en', 'kn', 'ta', 'te', 'mr', 'bn', 'ur'],
      ),
    );
    testWidgets('Searching', (t) => _languages(t, '09A_Host-Languages_Searching', query: 'Ta'));
    testWidgets(
      'No-Result',
      (t) => _languages(
        t,
        '09A_Host-Languages_No-Result',
        query: 'Xyz',
        body: const LanguagesBodyList(visible: [], selected: ['hi', 'en', 'kn'], max: 8),
      ),
    );
    testWidgets(
      'Loading',
      (t) => _languages(t, '09A_Host-Languages_Loading', body: const LanguagesBodyLoading(), enabled: false),
    );
    testWidgets(
      'Load-Failed',
      (t) => _languages(t, '09A_Host-Languages_Load-Failed', body: const LanguagesBodyFailed(), enabled: false),
    );
    testWidgets(
      'Offline',
      (t) => _languages(t, '09A_Host-Languages_Offline', notice: TopNotice.offline, enabled: false),
    );
    testWidgets('As-Sheet', (t) => _languages(t, '09A_Host-Languages_As-Sheet', sheet: true));
  });
}
