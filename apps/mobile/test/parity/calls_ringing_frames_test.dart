import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/calls/data/calls_models.dart';
import 'package:frndu_mobile/features/calls/incoming/incoming_countdown.dart';
import 'package:frndu_mobile/features/calls/incoming/incoming_view.dart';
import 'package:frndu_mobile/features/calls/moderation/moderation_overlay.dart';
import 'package:frndu_mobile/features/calls/ringing/ringing_controller.dart';
import 'package:frndu_mobile/features/calls/ringing/ringing_view.dart';
import 'package:frndu_mobile/features/calls/widgets/call_video_scene.dart';
import 'package:frndu_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:frndu_mobile/features/onboarding/permissions/permissions_view.dart';

import '../support/frame_harness.dart';

final _priya = MemoryImage(File('test/fixtures/calls/priya.jpg').readAsBytesSync());
final _rohan = MemoryImage(File('test/fixtures/calls/rohan.jpg').readAsBytesSync());
final _now = DateTime.utc(2026, 10, 26, 12);

CallSession _call(CallKind kind) => CallSession(
  id: 'CALL-1000',
  kind: kind,
  status: CallStatus.ringing,
  peer: const CallPeer(
    id: 'HST-1',
    name: 'Priya',
    verified: true,
    rating: 4.8,
    reviewCount: 120,
    languages: ['Hindi', 'English'],
  ),
  ratePerMinute: kind == CallKind.video ? 80 : 40,
  ringTimeout: const Duration(seconds: 30),
);

Future<void> _ringing(
  WidgetTester t,
  String frame, {
  CallKind kind = CallKind.video,
  RingingPhase phase = RingingPhase.ringing,
  bool offline = false,
}) async {
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: RingingView(
        kind: kind,
        phase: phase,
        call: _call(kind),
        offline: offline,
        photo: _priya,
        muted: false,
        speaker: false,
        onMute: () {},
        onCancel: () {},
        onSpeaker: () {},
        onBackToProfile: () {},
      ),
    ),
  );
  await expectParity(t, frame);
}

CallSession _incomingCall(CallKind kind) => CallSession(
  id: 'CALL-IN-1',
  kind: kind,
  status: CallStatus.ringing,
  peer: const CallPeer(id: 'USR-2001', name: 'Rohan_K', rechargedBadge: 5000),
  ringTimeout: const Duration(seconds: 30),
);

Future<void> _incoming(
  WidgetTester t,
  String frame, {
  CallKind kind = CallKind.video,
  int secs = 30,
  bool missed = false,
  bool accepting = false,
  bool cameraDialog = false,
}) async {
  final call = _incomingCall(kind);
  Widget screen = IncomingView(
    call: call,
    photo: _rohan,
    missed: missed,
    accepting: accepting,
    failed: false,
    countdown: IncomingCountdown(
      deadline: _now.add(Duration(seconds: secs)),
      total: call.ringTimeout,
    ),
    recharged: 'Recharged 5,000+',
    onMessage: () {},
    onDecline: () {},
    onAccept: () {},
    onAudioOnly: () {},
    onBackToDashboard: () {},
  );
  if (cameraDialog) {
    screen = Stack(
      fit: StackFit.expand,
      children: [
        screen,
        ColoredBox(color: AppColors.scrim),
        PermissionOffDialog(permission: AppPermission.camera, onOpenSettings: () {}, onNotNow: () {}),
      ],
    );
  }
  await pumpFrame(
    t,
    Scaffold(resizeToAvoidBottomInset: false, backgroundColor: AppColors.navy, body: screen),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  await expectParity(t, frame);
}

/// 38 Moderation Overlay. 19 Video Call is another worker's screen and is not built yet, so
/// behind the warning card the test draws only the blurred scene (photo, Navy 40% veil) and
/// masks the 19 header (name, timer, rate) and the 19 control panel; the card is ours.
Future<void> _moderation(WidgetTester t, String frame, ModerationLevel level) async {
  final terminated = level == ModerationLevel.terminated;
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (!terminated) CallVideoScene(photo: _priya, blur: true, dim: 0.4),
          ModerationOverlay(level: level, onUnderstand: () {}, onOk: () {}),
        ],
      ),
    ),
  );
  await expectParity(
    t,
    frame,
    masks: terminated
        ? const []
        : const [
            // 19 call header: name, verified badge, timer and rate (19 is not built yet).
            Rect.fromLTRB(16, 50, 240, 116),
            // 19 control panel: Mute, Video, End Call, Chat, Flip (19 is not built yet).
            Rect.fromLTRB(12, 676, 378, 812),
          ],
  );
}

void main() {
  group('17 Outbound Ringing', () {
    testWidgets('Ringing-Video', (t) => _ringing(t, '17_Outbound-Ringing_Ringing-Video'));
    testWidgets('Ringing-Voice', (t) => _ringing(t, '17_Outbound-Ringing_Ringing-Voice', kind: CallKind.voice));
    testWidgets('Connecting', (t) => _ringing(t, '17_Outbound-Ringing_Connecting', phase: RingingPhase.connecting));
    testWidgets(
      'Host-Unavailable',
      (t) => _ringing(t, '17_Outbound-Ringing_Host-Unavailable', phase: RingingPhase.unavailable),
    );
    testWidgets('Host-Busy', (t) => _ringing(t, '17_Outbound-Ringing_Host-Busy', phase: RingingPhase.busy));
    testWidgets(
      'Connection-Dropped',
      (t) => _ringing(t, '17_Outbound-Ringing_Connection-Dropped', phase: RingingPhase.dropped),
    );
    testWidgets('Offline', (t) => _ringing(t, '17_Outbound-Ringing_Offline', offline: true));
  });

  group('18 Incoming Call', () {
    testWidgets('Video-30s', (t) => _incoming(t, '18_Incoming-Call_Video-30s'));
    testWidgets('Voice-30s', (t) => _incoming(t, '18_Incoming-Call_Voice-30s', kind: CallKind.voice));
    testWidgets('Countdown-10s', (t) => _incoming(t, '18_Incoming-Call_Countdown-10s', secs: 10));
    testWidgets('Countdown-3s', (t) => _incoming(t, '18_Incoming-Call_Countdown-3s', secs: 3));
    testWidgets('Accepting', (t) => _incoming(t, '18_Incoming-Call_Accepting', secs: 18, accepting: true));
    testWidgets('Auto-Declined', (t) => _incoming(t, '18_Incoming-Call_Auto-Declined', secs: 0, missed: true));
    testWidgets(
      'Camera-Permission-Missing',
      (t) => _incoming(t, '18_Incoming-Call_Camera-Permission-Missing', secs: 20, cameraDialog: true),
    );
  });

  group('38 Moderation Overlay', () {
    testWidgets('First-Warning', (t) => _moderation(t, '38_Moderation-Overlay_First-Warning', ModerationLevel.warning));
    testWidgets(
      'Own-Camera-Flagged',
      (t) => _moderation(t, '38_Moderation-Overlay_Own-Camera-Flagged', ModerationLevel.ownCameraFlagged),
    );
    testWidgets(
      'Call-Terminated',
      (t) => _moderation(t, '38_Moderation-Overlay_Call-Terminated', ModerationLevel.terminated),
    );
  });
}
