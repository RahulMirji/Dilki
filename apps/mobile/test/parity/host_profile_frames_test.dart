@Tags(['parity'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/features/host_ops/profile/host_profile_view.dart';
import 'package:frndu_mobile/features/shell/app_shell_view.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';

import '../support/frame_harness.dart';

// 26 Host Profile & Rates (19 frames). The view is pumped with fixture state; the screen and the
// shell's host bar are drawn by the view's own bar tab (the shell is not part of these frames).

final _priya = MemoryImage(File('test/fixtures/calls/priya.jpg').readAsBytesSync());

void _noop() {}
void _noopRate({required bool video, required int perMinute}) {}

const _voiceRange = (min: 30, max: 80);
const _videoRange = (min: 60, max: 150);

HostProfileView _view({
  HostCoverLook cover = HostCoverLook.photo,
  ImageProvider? coverImage,
  int coverProgress = 0,
  HostAudioLook audio = HostAudioLook.recorded,
  double audioPlayed = 0.33,
  String audioTime = '00:04 / 00:12',
  String recordingTime = '00:00',
  String greeting = 'Hi! I love talking about music, movies and life. Say hello anytime.',
  bool greetingFocused = false,
  bool atLimit = false,
  List<String> languages = const ['Hindi', 'English', 'Kannada'],
  int voiceRate = 40,
  int videoRate = 90,
  int? rateLockedMinutes,
  HostSaveLook save = HostSaveLook.hidden,
  HostBannerLook banner = HostBannerLook.none,
  bool toast = false,
  bool unsavedDialog = false,
  ScrollController? scroll,
}) => HostProfileView(
  cover: cover,
  coverImage: coverImage ?? _priya,
  coverProgress: coverProgress,
  audio: audio,
  audioPlayed: audioPlayed,
  audioTime: audioTime,
  recordingTime: recordingTime,
  greeting: greeting,
  greetingController: TextEditingController(text: greeting),
  greetingFocusNode: FocusNode(),
  greetingFocused: greetingFocused,
  atLimit: atLimit,
  languages: languages,
  voiceRate: voiceRate,
  voiceRange: _voiceRange,
  videoRate: videoRate,
  videoRange: _videoRange,
  rateLockedMinutes: rateLockedMinutes,
  save: save,
  banner: banner,
  toast: toast,
  unsavedDialog: unsavedDialog,
  scrollController: scroll,
  onCover: _noop,
  onRecord: _noop,
  onDeleteAudio: _noop,
  onGreetingChanged: (_) {},
  onRate: _noopRate,
  onEditLanguages: _noop,
  onAccount: _noop,
  onSwitchUser: _noop,
  onSave: _noop,
);

// The toast and the dialog go in the shell's overlay, above the host bar (as the screen does).
Widget _frame(HostProfileView view) => Scaffold(
  resizeToAvoidBottomInset: false,
  body: Builder(
    builder: (context) => AppShellView(
      tab: ShellTab.hostProfile,
      unreadChats: 0,
      onTab: (_) {},
      overlay: view.overlay(context),
      child: view,
    ),
  ),
);

void main() {
  testWidgets('26 View', (t) async {
    await pumpFrame(t, _frame(_view()));
    await expectParity(t, '26_Host-Profile-Rates_View');
  });

  testWidgets('26 View-Scrolled', (t) async {
    final scroll = ScrollController(initialScrollOffset: 540);
    addTearDown(scroll.dispose);
    await pumpFrame(t, _frame(_view(scroll: scroll)));
    await expectParity(t, '26_Host-Profile-Rates_View-Scrolled');
  });

  testWidgets('26 Edited', (t) async {
    await pumpFrame(
      t,
      _frame(
        _view(
          greeting: 'Hi! I love talking about music, movies and life. Say hello anytime. Let’s chat!',
          greetingFocused: true,
          save: HostSaveLook.primary,
        ),
      ),
    );
    await expectParity(t, '26_Host-Profile-Rates_Edited');
  });

  testWidgets('26 Saving', (t) async {
    await pumpFrame(
      t,
      _frame(
        _view(
          greeting: 'Hi! I love talking about music, movies and life. Say hello anytime.',
          save: HostSaveLook.loading,
        ),
      ),
    );
    await expectParity(t, '26_Host-Profile-Rates_Saving');
  });

  testWidgets('26 Saved-Toast', (t) async {
    await pumpFrame(t, _frame(_view(toast: true)));
    await expectParity(t, '26_Host-Profile-Rates_Saved-Toast');
  });

  testWidgets('26 Cover-Empty', (t) async {
    await pumpFrame(t, _frame(_view(cover: HostCoverLook.empty, audio: HostAudioLook.empty, greeting: '')));
    await expectParity(t, '26_Host-Profile-Rates_Cover-Empty');
  });

  testWidgets('26 Cover-Uploading', (t) async {
    await pumpFrame(t, _frame(_view(cover: HostCoverLook.uploading, coverProgress: 60, save: HostSaveLook.hidden)));
    await expectParity(t, '26_Host-Profile-Rates_Cover-Uploading');
  });

  testWidgets('26 Cover-Under-Review', (t) async {
    await pumpFrame(t, _frame(_view(cover: HostCoverLook.review)));
    await expectParity(t, '26_Host-Profile-Rates_Cover-Under-Review');
  });

  testWidgets('26 Cover-Rejected', (t) async {
    await pumpFrame(t, _frame(_view(cover: HostCoverLook.rejected)));
    await expectParity(t, '26_Host-Profile-Rates_Cover-Rejected');
  });

  testWidgets('26 Audio-Empty', (t) async {
    await pumpFrame(t, _frame(_view(audio: HostAudioLook.empty)));
    await expectParity(t, '26_Host-Profile-Rates_Audio-Empty');
  });

  testWidgets('26 Audio-Recording', (t) async {
    await pumpFrame(t, _frame(_view(audio: HostAudioLook.recording, recordingTime: '00:07')));
    await expectParity(t, '26_Host-Profile-Rates_Audio-Recording');
  });

  testWidgets('26 Audio-Recorded', (t) async {
    await pumpFrame(t, _frame(_view(save: HostSaveLook.primary)));
    await expectParity(t, '26_Host-Profile-Rates_Audio-Recorded');
  });

  testWidgets('26 Audio-Uploading', (t) async {
    await pumpFrame(t, _frame(_view(audio: HostAudioLook.uploading, coverProgress: 45)));
    await expectParity(t, '26_Host-Profile-Rates_Audio-Uploading');
  });

  testWidgets('26 Audio-Under-Review', (t) async {
    await pumpFrame(t, _frame(_view(audio: HostAudioLook.review)));
    await expectParity(t, '26_Host-Profile-Rates_Audio-Under-Review');
  });

  testWidgets('26 Greeting-At-Limit', (t) async {
    const text =
        'Hi! I love talking about music, movies, food and life. Tell me about your day, I am a good listener. Say hi!';
    await pumpFrame(t, _frame(_view(greeting: text, atLimit: true, greetingFocused: true, save: HostSaveLook.primary)));
    await expectParity(t, '26_Host-Profile-Rates_Greeting-At-Limit');
  });

  testWidgets('26 Rate-Locked', (t) async {
    final scroll = ScrollController(initialScrollOffset: 540);
    addTearDown(scroll.dispose);
    await pumpFrame(t, _frame(_view(rateLockedMinutes: 42, scroll: scroll)));
    await expectParity(t, '26_Host-Profile-Rates_Rate-Locked');
  });

  testWidgets('26 Unsaved-Changes-Dialog', (t) async {
    await pumpFrame(
      t,
      _frame(
        _view(
          save: HostSaveLook.primary,
          greeting: 'Hi! I love talking about music, movies and life. Say hello anytime. Let’s chat!',
          unsavedDialog: true,
        ),
      ),
    );
    await expectParity(t, '26_Host-Profile-Rates_Unsaved-Changes-Dialog');
  });

  testWidgets('26 Offline', (t) async {
    await pumpFrame(t, _frame(_view(banner: HostBannerLook.offline)));
    await expectParity(t, '26_Host-Profile-Rates_Offline');
  });

  testWidgets('26 Error', (t) async {
    await pumpFrame(
      t,
      _frame(
        _view(
          banner: HostBannerLook.error,
          greeting: 'Hi! I love talking about music, movies and life. Say hello anytime. Let’s chat!',
          save: HostSaveLook.primary,
        ),
      ),
    );
    await expectParity(t, '26_Host-Profile-Rates_Error');
  });
}
