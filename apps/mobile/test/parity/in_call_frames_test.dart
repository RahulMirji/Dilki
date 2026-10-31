import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/calls/in_call/call_media.dart';
import 'package:frndu_mobile/features/calls/in_call/in_call_sheets.dart';
import 'package:frndu_mobile/features/calls/in_call/video_call_view.dart';
import 'package:frndu_mobile/features/calls/in_call/voice_call_view.dart';
import 'package:frndu_mobile/features/calls/low_balance/low_balance_widgets.dart';
import 'package:frndu_mobile/features/wallet/store/data/store_repository.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';

import '../support/frame_harness.dart';

// The full-bleed scene uses the call crops (as 17, 18 and 38); the PiP and avatars the square photos.
final _sceneP = MemoryImage(File('test/fixtures/calls/priya.jpg').readAsBytesSync());
final _priya = MemoryImage(File('test/fixtures/photos/priya.jpg').readAsBytesSync());
final _rohan = MemoryImage(File('test/fixtures/photos/rohan.jpg').readAsBytesSync());

void _noop() {}

Widget _video({
  CallMediaState media = const CallMediaState(),
  VideoCenter center = VideoCenter.none,
  bool low = false,
  int? grace,
  bool host = false,
  bool graceSheet = false,
  List<Widget> over = const [],
}) => Scaffold(
  resizeToAvoidBottomInset: false,
  body: Stack(
    fit: StackFit.expand,
    children: [
      VideoCallView(
        name: host ? 'Rohan_K' : 'Priya',
        verified: !host,
        timer: '03:25',
        rate: host ? null : 80,
        media: media,
        remotePhoto: host ? _rohan : _sceneP,
        remoteAvatar: host ? _rohan : _priya,
        localPhoto: host ? _priya : _rohan,
        localInitial: 'A',
        center: center,
        lowBalance: low,
        graceSeconds: grace,
        graceSheetOpen: graceSheet,
        onShield: _noop,
        onMute: _noop,
        onCamera: _noop,
        onEnd: _noop,
        onChat: _noop,
        onFlip: _noop,
        onAddDiamonds: _noop,
        onSwitchAudio: _noop,
        onKeepVideo: _noop,
      ),
      ...over,
    ],
  ),
);

Future<void> _frame(WidgetTester t, String frame, Widget w, {List<Rect> masks = const []}) async {
  await pumpFrame(t, w);
  await expectParity(t, frame, masks: masks);
}

/// The other side's face is hidden: their video is blurred under a light (15%) veil. Flutter's
/// Gaussian blur and the frame renderer's differ slightly on the photo's sharp hair edges, which
/// the 40% veil of 38 hides but 15% does not; the blurred band beside the PiP and above the
/// notice card is masked. Header, PiP, card and controls are still compared.
const _blurredEdges = [Rect.fromLTRB(0, 116, 268, 312), Rect.fromLTRB(268, 246, 390, 312)];

Widget _bottom(Widget sheet, {double scrim = 0.32}) => Stack(
  fit: StackFit.expand,
  children: [
    ColoredBox(color: AppColors.navy.withValues(alpha: scrim)),
    Align(alignment: Alignment.bottomCenter, child: sheet),
  ],
);

Widget _voice({
  CallMediaState media = const CallMediaState(),
  bool reconnecting = false,
  bool low = false,
  int? grace,
  bool reduced = false,
}) => Scaffold(
  resizeToAvoidBottomInset: false,
  body: VoiceCallView(
    name: 'Priya',
    verified: true,
    timer: '03:25',
    rate: 40,
    media: media,
    photo: _sceneP,
    reconnecting: reconnecting,
    reducedMotion: reduced,
    lowBalance: low,
    graceSeconds: grace,
    onMute: _noop,
    onEnd: _noop,
    onSpeaker: _noop,
    onAddDiamonds: _noop,
  ),
);

const _micro = [
  StoreBundle(
    id: 'M50',
    diamonds: 50,
    bonusPercent: 0,
    price: Money(amountMinor: 49, currency: 'USD'),
    vip: false,
  ),
  StoreBundle(
    id: 'M120',
    diamonds: 120,
    bonusPercent: 0,
    price: Money(amountMinor: 99, currency: 'USD'),
    vip: false,
  ),
  StoreBundle(
    id: 'M300',
    diamonds: 300,
    bonusPercent: 0,
    price: Money(amountMinor: 199, currency: 'USD'),
    vip: false,
  ),
];

Widget _lowSheet({String? purchasing, bool failed = false}) => _bottom(
  LowBalanceSheet(
    bundles: _micro,
    minutesLeft: 1,
    purchasing: purchasing,
    failed: failed,
    onBundle: (_) {},
    onSeeAll: _noop,
  ),
  scrim: 0.24,
);

void main() {
  group('19 Video Call', () {
    testWidgets('Connected', (t) => _frame(t, '19_Video-Call_Connected', _video()));
    testWidgets('Muted', (t) => _frame(t, '19_Video-Call_Muted', _video(media: const CallMediaState(muted: true))));
    testWidgets(
      'Camera-Off',
      (t) => _frame(t, '19_Video-Call_Camera-Off', _video(media: const CallMediaState(cameraOn: false))),
    );
    testWidgets(
      'Remote-Camera-Off',
      (t) => _frame(t, '19_Video-Call_Remote-Camera-Off', _video(media: const CallMediaState(remoteCameraOn: false))),
    );
    testWidgets('Low-Balance-Banner', (t) => _frame(t, '19_Video-Call_Low-Balance-Banner', _video(low: true)));
    testWidgets('Zero-Balance-Countdown', (t) => _frame(t, '19_Video-Call_Zero-Balance-Countdown', _video(grace: 12)));
    testWidgets('Weak-Connection', (t) => _frame(t, '19_Video-Call_Weak-Connection', _video(center: VideoCenter.weak)));
    testWidgets(
      'Reconnecting',
      (t) => _frame(t, '19_Video-Call_Reconnecting', _video(center: VideoCenter.reconnecting)),
    );
    testWidgets(
      'Screen-Recording-Warning',
      (t) => _frame(
        t,
        '19_Video-Call_Screen-Recording-Warning',
        _video(media: const CallMediaState(screenRecording: true)),
      ),
    );
    testWidgets(
      'Shield-Sheet',
      (t) => _frame(
        t,
        '19_Video-Call_Shield-Sheet',
        _video(
          over: [_bottom(const SafetySheet(onReport: _noop, onTips: _noop))],
        ),
      ),
    );
    testWidgets(
      'Chat-Drawer',
      (t) => _frame(
        t,
        '19_Video-Call_Chat-Drawer',
        _video(
          over: [
            _bottom(
              InCallChatDrawer(
                name: 'Priya',
                messages: const [
                  InCallMessage(text: 'Hi! How was your day?', mine: false),
                  InCallMessage(text: 'Pretty good, thanks!', mine: true),
                  InCallMessage(text: 'Glad to hear that', mine: false),
                ],
                controller: TextEditingController(),
                onSend: (_) {},
                onClose: _noop,
              ),
              scrim: 0.16,
            ),
          ],
        ),
      ),
    );
    testWidgets(
      'Host-Face-Not-Detected',
      (t) => _frame(
        t,
        '19_Video-Call_Host-Face-Not-Detected',
        _video(media: const CallMediaState(remoteFaceVisible: false)),
        masks: _blurredEdges,
      ),
    );
    testWidgets(
      'Own-Face-Not-Detected',
      (t) =>
          _frame(t, '19_Video-Call_Own-Face-Not-Detected', _video(media: const CallMediaState(ownFaceVisible: false))),
    );
    testWidgets(
      'Host-View-Caller-Face-Hidden',
      (t) => _frame(
        t,
        '19_Video-Call_Host-View-Caller-Face-Hidden',
        _video(host: true, media: const CallMediaState(remoteFaceVisible: false)),
        masks: _blurredEdges,
      ),
    );
    testWidgets(
      'Host-View-Own-Face-Hidden',
      (t) => _frame(
        t,
        '19_Video-Call_Host-View-Own-Face-Hidden',
        _video(host: true, media: const CallMediaState(ownFaceVisible: false)),
      ),
    );
  });

  group('20 Voice Call', () {
    testWidgets('Connected', (t) => _frame(t, '20_Voice-Call_Connected', _voice()));
    testWidgets('Muted', (t) => _frame(t, '20_Voice-Call_Muted', _voice(media: const CallMediaState(muted: true))));
    testWidgets(
      'Speaker-On',
      (t) => _frame(t, '20_Voice-Call_Speaker-On', _voice(media: const CallMediaState(route: AudioRoute.speaker))),
    );
    testWidgets(
      'Bluetooth-Connected',
      (t) => _frame(
        t,
        '20_Voice-Call_Bluetooth-Connected',
        _voice(media: const CallMediaState(route: AudioRoute.bluetooth)),
      ),
    );
    testWidgets('Low-Balance-Banner', (t) => _frame(t, '20_Voice-Call_Low-Balance-Banner', _voice(low: true)));
    testWidgets('Zero-Balance-Countdown', (t) => _frame(t, '20_Voice-Call_Zero-Balance-Countdown', _voice(grace: 12)));
    testWidgets('Reconnecting', (t) => _frame(t, '20_Voice-Call_Reconnecting', _voice(reconnecting: true)));
    testWidgets(
      'Host-Muted',
      (t) => _frame(t, '20_Voice-Call_Host-Muted', _voice(media: const CallMediaState(remoteMuted: true))),
    );
    testWidgets('Reduced-Motion', (t) => _frame(t, '20_Voice-Call_Reduced-Motion', _voice(reduced: true)));
  });

  group('22 Low Balance', () {
    testWidgets('Banner-Only', (t) => _frame(t, '22_Low-Balance_Banner-Only', _video(low: true)));
    testWidgets('Sheet-Open', (t) => _frame(t, '22_Low-Balance_Sheet-Open', _video(over: [_lowSheet()])));
    testWidgets(
      'Purchasing',
      (t) => _frame(t, '22_Low-Balance_Purchasing', _video(over: [_lowSheet(purchasing: 'M50')])),
    );
    testWidgets(
      'Success-Toast',
      (t) => _frame(
        t,
        '22_Low-Balance_Success-Toast',
        _video(
          // The floating toast keeps its distance from the bottom (top 660, 48 high, on the 844 frame).
          over: const [
            Positioned(
              left: 24,
              right: 24,
              bottom: 844 - 660 - 48,
              child: FrnduToast(message: '+50 diamonds added'),
            ),
          ],
        ),
      ),
    );
    testWidgets('Failed', (t) => _frame(t, '22_Low-Balance_Failed', _video(over: [_lowSheet(failed: true)])));
    testWidgets(
      'Grace-Countdown',
      (t) => _frame(t, '22_Low-Balance_Grace-Countdown', _video(grace: 15, graceSheet: true, over: [_lowSheet()])),
    );
    testWidgets(
      'Voice-Call-Sheet',
      (t) => _frame(t, '22_Low-Balance_Voice-Call-Sheet', Stack(children: [_voice(low: true), _lowSheet()])),
    );
  });
}
