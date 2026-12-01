import 'dart:io';
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/ended/call_ended_view.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_sheets.dart';
import 'package:dilki_mobile/features/calls/in_call/video_call_view.dart';
import 'package:dilki_mobile/features/calls/in_call/video_upgrade_widgets.dart';
import 'package:dilki_mobile/features/calls/in_call/voice_call_view.dart';
import 'package:dilki_mobile/features/calls/incoming/incoming_view.dart';
import 'package:dilki_mobile/features/calls/ringing/ringing_controller.dart';
import 'package:dilki_mobile/features/calls/ringing/ringing_view.dart';
import 'package:dilki_mobile/features/calls/widgets/call_design.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart' show loadAppFonts;

class _CallDesignBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}

const _call = CallSession(
  id: 'call-design',
  kind: CallKind.voice,
  status: CallStatus.ringing,
  peer: CallPeer(id: 'host-design', name: 'Priya', verified: true),
  ringTimeout: Duration(seconds: 30),
  role: CallRole.user,
  nonBillable: true,
);
const _remoteKey = ValueKey('remote-video-surface');
const _localKey = ValueKey('local-video-surface');
final _captureKey = GlobalKey();
final _previewNow = DateTime.utc(2026, 11, 30, 12);

void _noop() {}

Widget _ringing({VoidCallback onCancel = _noop, VoidCallback onMute = _noop, VoidCallback onSpeaker = _noop}) =>
    RingingView(
      kind: CallKind.voice,
      phase: RingingPhase.ringing,
      call: _call,
      offline: false,
      photo: null,
      muted: false,
      speaker: false,
      onMute: onMute,
      onCancel: onCancel,
      onSpeaker: onSpeaker,
      onBackToProfile: _noop,
    );

Widget _incoming({
  bool accepting = false,
  bool missed = false,
  bool attention = true,
  VoidCallback onAccept = _noop,
  VoidCallback onDecline = _noop,
}) => IncomingView(
  call: _call,
  photo: null,
  missed: missed,
  accepting: accepting,
  attention: attention,
  failed: false,
  countdown: const Text('30 s'),
  recharged: null,
  onMessage: _noop,
  onDecline: onDecline,
  onAccept: onAccept,
  onBackToDashboard: _noop,
);

Widget _voice({
  VoidCallback onMute = _noop,
  VoidCallback onVideo = _noop,
  VoidCallback onSpeaker = _noop,
  VoidCallback onEnd = _noop,
  VoidCallback onChat = _noop,
  VoidCallback onEmojis = _noop,
  Widget? upgrade,
}) => VoiceCallView(
  name: 'Priya',
  verified: true,
  timer: '03:25',
  rate: null,
  media: const CallMediaState(remoteSpeaking: true),
  photo: null,
  nonBillable: true,
  upgrade: upgrade,
  onMute: onMute,
  onVideo: onVideo,
  onChat: onChat,
  onEmojis: onEmojis,
  onMinimize: _noop,
  onMore: _noop,
  onEnd: onEnd,
  onSpeaker: onSpeaker,
  onAddDiamonds: _noop,
);

Widget _video({
  VideoCenter center = VideoCenter.none,
  CallMediaState media = const CallMediaState(),
  VoidCallback onFlip = _noop,
  VoidCallback onChat = _noop,
  VoidCallback onMinimize = _noop,
}) => VideoCallView(
  name: 'Priya',
  verified: true,
  timer: '03:25',
  rate: null,
  media: media,
  remotePhoto: null,
  remoteAvatar: null,
  localPhoto: null,
  localInitial: 'R',
  remoteVideo: const ColoredBox(key: _remoteKey, color: AppColors.blueTint),
  localVideo: const ColoredBox(key: _localKey, color: AppColors.coralTint),
  center: center,
  onShield: _noop,
  onMute: _noop,
  onCamera: _noop,
  onEnd: _noop,
  onChat: onChat,
  onFlip: onFlip,
  onMinimize: onMinimize,
  onSpeaker: _noop,
  onAddDiamonds: _noop,
  onDismissWeak: _noop,
);

Future<void> _pump(
  WidgetTester tester,
  Widget view, {
  Size size = const Size(390, 844),
  Locale locale = const Locale('en'),
  double textScale = 1,
  bool motion = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = const FakeViewPadding(top: 47, bottom: 34)
    ..viewPadding = const FakeViewPadding(top: 47, bottom: 34);
  await loadAppFonts();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [clockProvider.overrideWithValue(() => _previewNow)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: !motion),
          child: child!,
        ),
        home: RepaintBoundary(
          key: _captureKey,
          child: Scaffold(body: view),
        ),
      ),
    ),
  );
  if (motion) {
    await tester.pump();
  } else {
    await tester.pumpAndSettle();
  }
}

Future<void> _preview(WidgetTester tester, String name) async {
  if (Platform.environment['DILKI_CALL_PREVIEW'] != '1') return;
  await tester.pumpAndSettle();
  final boundary = _captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final directory = Directory('../../.local/voice/design-preview');
      await directory.create(recursive: true);
      await File('${directory.path}/$name.png').writeAsBytes(data!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

void _expectCircularIdentity(WidgetTester tester, {double diameter = 160}) {
  final avatar = find.byType(CallAvatar).first;
  expect(tester.getSize(avatar), Size.square(diameter));
  final circle = find.descendant(of: avatar, matching: find.byType(ClipOval));
  expect(circle, findsOneWidget);
  final size = tester.getSize(circle);
  expect(size.width, size.height);
}

void main() {
  _CallDesignBinding();

  testWidgets('outgoing dock disables media before answer and keeps cancellation available', (tester) async {
    addTearDown(tester.view.reset);
    final invoked = <String>[];
    await _pump(
      tester,
      _ringing(
        onMute: () => invoked.add('mute'),
        onSpeaker: () => invoked.add('speaker'),
        onCancel: () => invoked.add('cancel'),
      ),
    );

    final dock = tester.widget<CallControls>(find.byType(CallControls));
    expect(dock.actions, hasLength(6));
    expect(dock.actions.take(5).every((action) => action.onPressed == null), isTrue);
    expect(dock.actions.last.destructive, isTrue);
    final buttons = find.descendant(of: find.byType(CallControls), matching: find.byType(InkWell));
    expect(buttons, findsNWidgets(6));
    for (var index = 0; index < 6; index++) {
      await tester.tap(buttons.at(index));
    }
    expect(invoked, ['cancel']);
    _expectCircularIdentity(tester);
    await _preview(tester, 'outgoing');
  });

  testWidgets('connected voice dock invokes mute, video, audio and end independently', (tester) async {
    addTearDown(tester.view.reset);
    final invoked = <String>[];
    await _pump(
      tester,
      _voice(
        onMute: () => invoked.add('mute'),
        onVideo: () => invoked.add('video'),
        onSpeaker: () => invoked.add('audio'),
        onEnd: () => invoked.add('end'),
        onChat: () => invoked.add('chat'),
        onEmojis: () => invoked.add('emojis'),
      ),
    );

    final dock = tester.widget<CallControls>(find.byType(CallControls));
    expect(dock.actions, hasLength(6));
    expect(dock.actions.every((action) => action.onPressed != null), isTrue);
    final buttons = find.descendant(of: find.byType(CallControls), matching: find.byType(InkWell));
    for (var index = 0; index < 6; index++) {
      expect(tester.getSize(buttons.at(index)).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(buttons.at(index));
    }
    expect(invoked, ['audio', 'video', 'mute', 'emojis', 'chat', 'end']);
    _expectCircularIdentity(tester);
    expect(tester.widget<CallAvatar>(find.byType(CallAvatar)).speaking, isTrue);
    await _preview(tester, 'voice-connected');
  });

  testWidgets('incoming identity has explicit single-tap actions', (tester) async {
    addTearDown(tester.view.reset);
    await _pump(tester, _incoming());
    final avatar = tester.widget<CallAvatar>(find.byType(CallAvatar));
    _expectCircularIdentity(tester, diameter: avatar.diameter);
    expect(find.text('Tap to answer'), findsOneWidget);
    expect(find.bySemanticsLabel('Answer'), findsOneWidget);
    expect(find.bySemanticsLabel('Decline'), findsOneWidget);
    await _preview(tester, 'incoming');
  });

  testWidgets('Answer wiggles and pulses; one tap stops motion and emits one haptic', (tester) async {
    addTearDown(tester.view.reset);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final feedback = <String>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') feedback.add(call.arguments as String);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    var accepts = 0, declines = 0;
    await _pump(tester, _incoming(onAccept: () => accepts++, onDecline: () => declines++), motion: true);
    await tester.pump(const Duration(milliseconds: 280));
    Transform transform(String key) => tester.widget<Transform>(find.byKey(Key(key)));
    expect(transform('incoming-answer-wiggle').transform.storage[12].abs(), greaterThan(0));
    expect(transform('incoming-answer-pulse').transform.storage[0], greaterThan(1));
    await tester.tap(find.bySemanticsLabel('Answer'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Answer'));
    await tester.tap(find.bySemanticsLabel('Decline'));
    await tester.pump(const Duration(seconds: 1));
    expect(accepts, 1);
    expect(declines, 0);
    expect(feedback, ['HapticFeedbackType.lightImpact']);
    expect(transform('incoming-answer-wiggle').transform.storage[12], 0);
    expect(transform('incoming-answer-pulse').transform.storage[0], 1);
  });

  testWidgets('reduced motion, permission overlay and app pause stop Answer attention', (tester) async {
    addTearDown(tester.view.reset);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    Future<void> still() async {
      await tester.pump(const Duration(milliseconds: 300));
      final pulse = tester.widget<Transform>(find.byKey(const Key('incoming-answer-pulse')));
      expect(pulse.transform.storage[0], 1);
    }

    await _pump(tester, _incoming());
    await still();
    await _pump(tester, _incoming(attention: false), motion: true);
    await still();
    await _pump(tester, _incoming(), motion: true);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await still();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _pump(tester, _incoming(accepting: true), motion: true);
    await still();
    await _pump(tester, _incoming(missed: true), motion: true);
    expect(find.byKey(const Key('incoming-answer-pulse')), findsNothing);
  });

  testWidgets('larger ended identities keep host and caller dismissal visible in every locale', (tester) async {
    addTearDown(tester.view.reset);
    final comment = TextEditingController();
    try {
      for (final role in [CallRole.host, CallRole.user]) {
        final host = role == CallRole.host;
        final portrait = AssetImage(host ? 'assets/avatars/v1-male-02.webp' : 'assets/avatars/v1-female-01.webp');
        for (final language in ['en', 'hi', 'kn', 'ta', 'te']) {
          final locale = Locale(language);
          final l = lookupAppLocalizations(locale);
          for (final compact in [false, true]) {
            await _pump(
              tester,
              CallEndedView(
                summary: CallSummary(
                  callId: 'ended-design',
                  role: role,
                  kind: CallKind.video,
                  counterpart: CallSummaryPeer(name: host ? 'Giri' : 'Shreya M'),
                  durationSeconds: 84,
                  rateable: false,
                  nonBillable: true,
                  endReason: CallEndReason.hungUp,
                ),
                photo: portrait,
                commentController: comment,
                onClose: _noop,
                onSubmit: _noop,
                onSkip: _noop,
                onRatingChanged: (_) {},
                onTagToggled: (_) {},
                onFriendToggled: _noop,
                onFavoriteToggled: _noop,
                onReport: _noop,
                onCallAgain: host ? null : _noop,
              ),
              size: compact ? const Size(320, 640) : const Size(390, 844),
              locale: locale,
              textScale: compact ? 1.3 : 1,
            );
            await tester.runAsync(() => precacheImage(portrait, tester.element(find.byType(CallEndedView))));
            await tester.pump();
            expect(tester.takeException(), isNull, reason: '$role $language compact=$compact');
            _expectCircularIdentity(tester, diameter: compact ? 112 : 176);
            final avatar = tester.getRect(find.byType(CallAvatar));
            final note = tester.getRect(find.text(l.callNonBillable));
            expect(avatar.top, greaterThan(tester.getRect(find.byType(CallBrandHeader)).bottom));
            expect(avatar.bottom, lessThan(note.top));
            expect(find.text(l.endedDone).hitTestable(), findsOneWidget);
            expect(tester.getRect(find.text(l.endedDone)).bottom, lessThanOrEqualTo(compact ? 606 : 810));
            expect(find.text(l.callAgain), host ? findsNothing : findsOneWidget);
            if (language == 'en') {
              await _preview(tester, 'ended-${host ? 'host' : 'caller'}-${compact ? 'compact' : 'large'}');
            }
          }
        }
      }
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      comment.dispose();
    }
  });

  testWidgets('video fills the viewport while its preview and controls respect safe areas', (tester) async {
    addTearDown(tester.view.reset);
    const viewport = Size(390, 844);
    await _pump(tester, _video(), size: viewport);

    expect(tester.getRect(find.byKey(_remoteKey)), Offset.zero & viewport);
    final local = tester.getRect(find.byKey(_localKey));
    final dock = tester.getRect(find.byType(CallControls));
    expect(local.top, greaterThanOrEqualTo(47));
    expect(local.right, lessThanOrEqualTo(viewport.width - 16));
    expect(local.bottom, lessThan(dock.top));
    expect(dock.bottom, lessThanOrEqualTo(viewport.height - 34));
    expect(dock.left, greaterThanOrEqualTo(16));
    expect(dock.right, lessThanOrEqualTo(viewport.width - 16));
    expect(tester.widget<CallControls>(find.byType(CallControls)).overVideo, isTrue);
    final flipLabel = lookupAppLocalizations(const Locale('en')).inCallFlip;
    final flip = find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.label == flipLabel);
    expect(flip, findsOneWidget);
    expect(tester.getRect(flip).overlaps(local), isTrue);
    await _preview(tester, 'video-fullscreen');
  });

  testWidgets('video taps swap surfaces and hide chrome without media actions', (tester) async {
    addTearDown(tester.view.reset);
    var flips = 0, chats = 0, minimizes = 0;
    await _pump(tester, _video(onFlip: () => flips++, onChat: () => chats++, onMinimize: () => minimizes++));
    const viewport = Size(390, 844);
    final pip = find.byKey(const ValueKey('call-picture-in-picture'));
    final flip = find.byKey(const ValueKey('call-camera-flip'));
    await tester.tap(flip);
    await tester.pump();
    expect(flips, 1);
    expect(tester.getRect(find.byKey(_remoteKey)), Offset.zero & viewport);
    await tester.tap(pip);
    await tester.pump();
    expect(tester.getRect(find.byKey(_localKey)), Offset.zero & viewport);
    expect(tester.getRect(find.byKey(_remoteKey)).width, lessThan(160));
    expect(tester.getRect(flip).overlaps(tester.getRect(pip)), isFalse);
    await tester.tap(flip);
    await tester.pump();
    expect(flips, 2);
    await _preview(tester, 'video-self-main');
    await tester.tap(find.bySemanticsLabel('Minimize call'));
    await tester.pump();
    expect(minimizes, 1);
    expect(find.byType(CallControls), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Chat'));
    await tester.pump();
    expect(chats, 1);
    await tester.tapAt(const Offset(40, 400));
    await tester.pump();
    expect(find.byType(CallControls), findsNothing);
    expect(find.byType(CallPeerHeader), findsNothing);
    expect(flip, findsNothing);
    expect(tester.getRect(find.byKey(_localKey)), Offset.zero & viewport);
    await _preview(tester, 'video-self-hidden');
    await tester.tap(pip);
    await tester.pump();
    expect(find.byType(CallControls), findsNothing);
    expect(tester.getRect(find.byKey(_remoteKey)), Offset.zero & viewport);
    await _preview(tester, 'video-remote-hidden');
    await tester.tapAt(const Offset(40, 400));
    await tester.pump();
    expect(find.byType(CallControls), findsOneWidget);
    expect(find.byType(CallPeerHeader), findsOneWidget);
    expect(flips, 2);
    expect(chats, 1);
    expect(minimizes, 1);
    await tester.tap(find.text('Priya'));
    await tester.pump();
    expect(find.byType(CallControls), findsNothing);
    await tester.tapAt(const Offset(40, 400));
    await tester.pump();
    expect(find.byType(CallControls), findsOneWidget);
  });

  testWidgets('chat and reactions display future UI without pretending to send', (tester) async {
    addTearDown(tester.view.reset);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    for (final language in ['en', 'hi', 'kn', 'ta', 'te']) {
      final l = lookupAppLocalizations(Locale(language));
      var sends = 0;
      await _pump(
        tester,
        InCallChatDrawer(
          name: 'Priya',
          messages: const [InCallMessage(text: 'Unsent fixture', mine: true)],
          controller: controller,
          available: false,
          onSend: (_) => sends++,
          onClose: _noop,
        ),
        size: const Size(320, 640),
        locale: Locale(language),
        textScale: 1.3,
      );
      expect(find.text(l.callChatSoon), findsOneWidget);
      expect(find.text('Unsent fixture'), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      await tester.tap(find.bySemanticsLabel(l.inCallSend));
      await tester.pump();
      expect(sends, 0);
      expect(tester.takeException(), isNull);
      if (language == 'en') await _preview(tester, 'chat-coming-soon');
      await _pump(
        tester,
        const CallReactionsSheet(),
        size: const Size(320, 640),
        locale: Locale(language),
        textScale: 1.3,
      );
      expect(find.text(l.callReactionsSoon), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (language == 'en') await _preview(tester, 'reactions-coming-soon');
    }
  });

  for (final language in ['hi', 'kn', 'ta', 'te']) {
    testWidgets('all call layouts fit 320x640 with 1.3x $language text', (tester) async {
      addTearDown(tester.view.reset);
      final views = <String, Widget>{
        'outgoing': _ringing(),
        'incoming': _incoming(),
        'voice': _voice(),
        'video': _video(),
        'video-camera-off': _video(media: const CallMediaState(cameraOn: false, remoteCameraOn: false)),
        'video-weak': _video(center: VideoCenter.weak),
      };
      for (final entry in views.entries) {
        await _pump(tester, entry.value, size: const Size(320, 640), locale: Locale(language), textScale: 1.3);
        expect(tester.takeException(), isNull, reason: '${entry.key}: $language');
        final dock = tester.getRect(
          entry.key == 'incoming' ? find.byKey(const Key('incoming-answer-pulse')) : find.byType(CallControls),
        );
        expect(dock.width, lessThanOrEqualTo(320), reason: '${entry.key}: $language dock width');
        if (entry.key == 'voice' || entry.key == 'video') {
          expect(dock.bottom, lessThanOrEqualTo(606), reason: '${entry.key}: $language bottom safe area');
        }
        if (entry.key == 'voice') {
          final avatar = tester.getRect(find.byType(CallAvatar));
          final header = tester.getRect(find.byType(CallPeerHeader));
          final note = tester.getRect(find.text(lookupAppLocalizations(Locale(language)).callNonBillable));
          expect(avatar.top, greaterThanOrEqualTo(header.bottom), reason: '$language full avatar top');
          expect(avatar.bottom, lessThan(note.top), reason: '$language full avatar bottom');
        }
        if ((language == 'ta' || language == 'te') && (entry.key == 'voice' || entry.key == 'video')) {
          await _preview(tester, '${entry.key}-small-${language == 'ta' ? 'tamil' : 'telugu'}');
        }
      }
    });
  }

  testWidgets('ended, video offer and pending request fit small translated screens', (tester) async {
    addTearDown(tester.view.reset);
    final comment = TextEditingController();
    const portrait = AssetImage('assets/avatars/v1-female-01.webp');
    try {
      for (final language in ['en', 'hi', 'kn', 'ta', 'te']) {
        final locale = Locale(language);
        final l = lookupAppLocalizations(locale);
        final views = <String, Widget>{
          'ended': CallEndedView(
            summary: const CallSummary(
              callId: 'call-design',
              role: CallRole.user,
              counterpart: CallSummaryPeer(name: 'Priya', id: 'host-design'),
              durationSeconds: 205,
              rateable: false,
              nonBillable: true,
              endReason: CallEndReason.hungUp,
            ),
            photo: portrait,
            commentController: comment,
            onClose: _noop,
            onSubmit: _noop,
            onSkip: _noop,
            onRatingChanged: (_) {},
            onTagToggled: (_) {},
            onFriendToggled: _noop,
            onFavoriteToggled: _noop,
            onReport: _noop,
            onCallAgain: _noop,
          ),
          'video-request': _voice(
            upgrade: VideoAskCard(
              name: 'Priya',
              videoRate: 80,
              deadline: _previewNow.add(const Duration(seconds: 15)),
              total: const Duration(seconds: 15),
              onCancel: _noop,
            ),
          ),
          'video-offer': Stack(
            fit: StackFit.expand,
            children: [
              _voice(),
              VideoOfferModal(
                name: 'Priya',
                videoRate: 80,
                netPerMinute: null,
                deadline: _previewNow.add(const Duration(seconds: 15)),
                total: const Duration(seconds: 15),
                answering: false,
                cameraBlocked: false,
                onAccept: _noop,
                onDecline: _noop,
                onOpenSettings: _noop,
              ),
            ],
          ),
        };
        for (final entry in views.entries) {
          await _pump(tester, entry.value, size: const Size(320, 640), locale: locale, textScale: 1.3);
          if (entry.key == 'ended') {
            await tester.runAsync(() => precacheImage(portrait, tester.element(find.byType(CallEndedView))));
            await tester.pump();
            _expectCircularIdentity(tester, diameter: 112);
            expect(find.text(l.endedCallEnded), findsOneWidget);
            expect(find.text(l.callAgain), findsOneWidget);
            expect(tester.getRect(find.text(l.endedDone)).bottom, lessThanOrEqualTo(606));
            expect(
              tester.getRect(find.text(l.callNonBillable)).bottom,
              lessThan(tester.getRect(find.text(l.callAgain)).top),
            );
          } else if (entry.key == 'video-request') {
            expect(find.text(l.videoAskCancel), findsOneWidget);
            expect(find.text(l.callVoiceContinues), findsOneWidget);
            expect(find.text(l.videoAskCancel).hitTestable(), findsOneWidget);
            expect(
              tester.getRect(find.text(l.videoAskCancel)).bottom,
              lessThan(tester.getRect(find.byType(CallControls)).top),
            );
          } else {
            expect(find.text(l.callAcceptVideo), findsOneWidget);
            expect(find.text(l.callKeepVoice), findsOneWidget);
          }
          expect(tester.takeException(), isNull, reason: '${entry.key}: $language');
          if (language == 'en' || language == 'ta') {
            await _preview(tester, '${entry.key}-small-$language');
          }
        }
      }
    } finally {
      // Video request countdowns own timers. Unmount before fake-clock verification.
      await tester.pumpWidget(const SizedBox.shrink());
      comment.dispose();
    }
  });
}
