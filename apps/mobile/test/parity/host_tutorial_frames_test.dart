@Tags(['parity'])
library;

import 'package:dilki_mobile/features/host_onboarding/tutorial/host_tutorial_controller.dart';
import 'package:dilki_mobile/features/host_onboarding/tutorial/host_tutorial_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/host_tutorial/host_tutorial_fixtures.dart';
import '../support/frame_harness.dart';

// 11A Host Tutorial & Terms (`gen_11a` in _gen/screens_c.py), filled with the frames' sample cards.

void _noop() {}

enum _Box { locked, unchecked, checked, highlight }

TutorialReady _ready({
  double? video,
  _Box box = _Box.locked,
  bool updated = false,
  bool saving = false,
  bool saveFailed = false,
}) => TutorialReady(
  tutorial: sampleTutorial(video: video != null, updated: updated),
  showVideo: video != null,
  watched: video ?? 0,
  // Static variant: anything but locked means the end was reached.
  reachedEnd: video == null && box != _Box.locked,
  checked: box == _Box.checked,
  highlight: box == _Box.highlight,
  saving: saving,
  saveFailed: saveFailed,
);

Future<void> _frame(WidgetTester t, String frame, TutorialState state, {double scroll = 0, bool online = true}) async {
  final controller = ScrollController(initialScrollOffset: scroll);
  addTearDown(controller.dispose);
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: HostTutorialView(
        state: state,
        online: online,
        scrollController: controller,
        onReachedEnd: _noop,
        onPlayVideo: _noop,
        onToggle: (_) {},
        onTerms: _noop,
        onAccept: _noop,
        onRetry: _noop,
      ),
    ),
  );
  await expectParity(t, '11A_Host-Tutorial-Terms_$frame');
}

void main() {
  group('11A Host Tutorial & Terms', () {
    testWidgets('Static-Top', (t) => _frame(t, 'Static-Top', _ready()));
    testWidgets(
      'Static-End-Unchecked',
      (t) => _frame(t, 'Static-End-Unchecked', _ready(box: _Box.unchecked), scroll: 300),
    );
    testWidgets('Static-End-Checked', (t) => _frame(t, 'Static-End-Checked', _ready(box: _Box.checked), scroll: 300));
    testWidgets('Video-Locked', (t) => _frame(t, 'Video-Locked', _ready(video: 0.4)));
    testWidgets('Video-Locked-End', (t) => _frame(t, 'Video-Locked-End', _ready(video: 0.4), scroll: 520));
    testWidgets(
      'Video-Unlocked',
      (t) => _frame(t, 'Video-Unlocked', _ready(video: 0.92, box: _Box.highlight), scroll: 520),
    );
    testWidgets(
      'Video-Checked',
      (t) => _frame(t, 'Video-Checked', _ready(video: 0.92, box: _Box.checked), scroll: 520),
    );
    testWidgets('Terms-Updated', (t) => _frame(t, 'Terms-Updated', _ready(updated: true)));
    testWidgets('Saving', (t) => _frame(t, 'Saving', _ready(box: _Box.checked, saving: true), scroll: 300));
    testWidgets('Error', (t) => _frame(t, 'Error', _ready(box: _Box.checked, saveFailed: true), scroll: 300));
    testWidgets('Offline', (t) => _frame(t, 'Offline', _ready(box: _Box.checked), scroll: 300, online: false));
  });
}
