import 'dart:io';

import 'package:dilki_mobile/features/match/data/match_repository.dart';
import 'package:dilki_mobile/features/match/radar/radar_controller.dart';
import 'package:dilki_mobile/features/match/radar/radar_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

final _me = MemoryImage(File('test/fixtures/home/rohan.jpg').readAsBytesSync());

/// Goldens are still moments: the orbit is drawn at turn 0.
const _still = AlwaysStoppedAnimation<double>(0);

Future<void> _radar(
  WidgetTester t,
  String frame, {
  MatchMode mode = MatchMode.video,
  RadarPhase phase = RadarPhase.searching,
  bool offline = false,
  bool orbit = true,
}) async {
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: RadarView(
        mode: mode,
        phase: phase,
        offline: offline,
        photo: _me,
        initial: 'R',
        orbitTurns: orbit ? _still : null,
        onCancel: () {},
        onTryAgain: () {},
        onBackHome: () {},
      ),
    ),
  );
  await expectParity(t, frame);
}

void main() {
  group('15 Matching Radar', () {
    testWidgets('Searching', (t) => _radar(t, '15_Matching-Radar_Searching'));
    testWidgets('Searching-Voice', (t) => _radar(t, '15_Matching-Radar_Searching-Voice', mode: MatchMode.voice));
    testWidgets('Still-Looking', (t) => _radar(t, '15_Matching-Radar_Still-Looking', phase: RadarPhase.stillLooking));
    testWidgets(
      'No-Hosts-Available',
      (t) => _radar(t, '15_Matching-Radar_No-Hosts-Available', phase: RadarPhase.noHosts),
    );
    testWidgets('Cancelled', (t) => _radar(t, '15_Matching-Radar_Cancelled', phase: RadarPhase.cancelling));
    testWidgets('Reduced-Motion', (t) => _radar(t, '15_Matching-Radar_Reduced-Motion', orbit: false));
    testWidgets('Offline', (t) => _radar(t, '15_Matching-Radar_Offline', offline: true));
  });
}
