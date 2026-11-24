import 'dart:io';

import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/ended/call_ended_controller.dart';
import 'package:dilki_mobile/features/calls/ended/call_ended_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

final _priya = MemoryImage(File('test/fixtures/photos/priya.jpg').readAsBytesSync());
final _rohan = MemoryImage(File('test/fixtures/photos/rohan.jpg').readAsBytesSync());

CallSummary _userSummary({bool short = false}) => CallSummary(
  callId: 'CALL-1000',
  role: CallRole.user,
  counterpart: const CallSummaryPeer(name: 'Priya', photoUrl: 'priya.jpg'),
  durationSeconds: short ? 24 : 760,
  diamondsSpent: short ? 40 : 480,
  rateable: !short,
);

CallSummary _hostSummary() => const CallSummary(
  callId: 'CALL-1000',
  role: CallRole.host,
  counterpart: CallSummaryPeer(name: 'Rohan_K', photoUrl: 'rohan.jpg'),
  durationSeconds: 760,
  rateable: false,
  hostEarnings: HostEarnings(grossDiamonds: 1016, commissionPercent: 30, commissionDiamonds: 305, netDiamonds: 711),
);

Widget _view(
  CallSummary summary,
  ImageProvider photo, {
  int rating = 0,
  Set<CallTag> tags = const {},
  bool friend = false,
  bool fav = false,
  bool submitting = false,
  EndedBannerKind? banner,
}) => CallEndedView(
  summary: summary,
  rating: rating,
  selectedTags: tags,
  commentController: TextEditingController(),
  addFriend: friend,
  addFavorite: fav,
  submitting: submitting,
  banner: banner,
  photo: photo,
  onClose: () {},
  onSkip: () {},
  onSubmit: () {},
  onRatingChanged: (_) {},
  onTagToggled: (_) {},
  onFriendToggled: () {},
  onFavoriteToggled: () {},
  onReport: () {},
);

Future<void> _endedUser(
  WidgetTester t,
  String frame, {
  int rating = 0,
  Set<CallTag> tags = const {},
  bool friend = false,
  bool short = false,
  bool submitting = false,
  EndedBannerKind? banner,
}) async {
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: _view(
        _userSummary(short: short),
        _priya,
        rating: rating,
        tags: tags,
        friend: friend,
        submitting: submitting,
        banner: banner,
      ),
    ),
  );
  await expectParity(t, frame);
}

Future<void> _endedHost(WidgetTester t, String frame) async {
  await pumpFrame(t, Scaffold(resizeToAvoidBottomInset: false, body: _view(_hostSummary(), _rohan)));
  await expectParity(t, frame);
}

void main() {
  group('23 Call Ended parity', () {
    testWidgets('23_Call-Ended_User-Rate', (t) => _endedUser(t, '23_Call-Ended_User-Rate'));
    testWidgets(
      '23_Call-Ended_User-Rated',
      (t) =>
          _endedUser(t, '23_Call-Ended_User-Rated', rating: 5, tags: {CallTag.friendly, CallTag.polite}, friend: true),
    );
    testWidgets('23_Call-Ended_Low-Rating-Prompt', (t) => _endedUser(t, '23_Call-Ended_Low-Rating-Prompt', rating: 2));
    testWidgets('23_Call-Ended_Short-Call', (t) => _endedUser(t, '23_Call-Ended_Short-Call', short: true));
    testWidgets(
      '23_Call-Ended_Submitting',
      (t) => _endedUser(t, '23_Call-Ended_Submitting', rating: 4, submitting: true),
    );
    testWidgets(
      '23_Call-Ended_Error',
      (t) => _endedUser(t, '23_Call-Ended_Error', rating: 4, banner: EndedBannerKind.error),
    );
    testWidgets(
      '23_Call-Ended_Offline-Queued',
      (t) => _endedUser(t, '23_Call-Ended_Offline-Queued', rating: 4, banner: EndedBannerKind.offline),
    );
    testWidgets('23_Call-Ended_Host-Summary', (t) => _endedHost(t, '23_Call-Ended_Host-Summary'));
  });
}
