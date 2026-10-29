@Tags(['parity'])
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/hosts/profile/host_profile_controller.dart';
import 'package:frndu_mobile/features/hosts/profile/host_profile_view.dart';
import 'package:frndu_mobile/features/safety/report/data/report_repository.dart';
import 'package:frndu_mobile/features/safety/report/report_controller.dart';
import 'package:frndu_mobile/features/safety/report/report_sheet_view.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';

import '../fixtures/hosts/hosts_fixtures.dart';
import '../support/frame_harness.dart';

// 39 Report Sheet (7 frames) over 16 Host Profile, which the frames draw behind the scrim.

void _noop() {}

final _photos = <String, ImageProvider>{};
ImageProvider? _photo(String? url) {
  if (url == null) return null;
  final file = File('test/fixtures/hosts/$url');
  if (!file.existsSync()) return null;
  return _photos.putIfAbsent(url, () => MemoryImage(file.readAsBytesSync()));
}

const _priya = TargetLoaded(ReportTarget(id: 'h_priya', name: 'Priya'));

Future<void> _frame(WidgetTester t, String frame, ReportState s, {bool online = true}) async {
  final comment = TextEditingController();
  final focus = FocusNode();
  final scroll = ScrollController();
  addTearDown(comment.dispose);
  addTearDown(focus.dispose);
  addTearDown(scroll.dispose);
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          HostProfileView(
            state: HostProfileState(load: ProfileReady(sampleProfile())),
            online: true,
            now: sampleNow,
            scrollController: scroll,
            photoOf: _photo,
            onBack: _noop,
            onFavorite: _noop,
            onMore: _noop,
            onPlayIntro: _noop,
            onReadMore: _noop,
            onShowMoreReviews: _noop,
            onMessage: _noop,
            onCall: (_) {},
            onRetry: _noop,
          ),
          ColoredBox(color: AppColors.scrim),
          Align(
            alignment: Alignment.bottomCenter,
            child: ReportSheetView(
              state: s,
              deviceOnline: online,
              commentController: comment,
              commentFocus: focus,
              onClose: _noop,
              onReason: (_) {},
              onPickScreenshot: _noop,
              onRemoveScreenshot: _noop,
              onSubmit: _noop,
              onRetryTarget: _noop,
              onDone: _noop,
            ),
          ),
        ],
      ),
    ),
  );
  // Behind the scrim the frames draw 16 Host Profile (compared on its own frames): masked above
  // the sheet so only the scrim's tint over it and the sheet are compared.
  final sheetTop = t.getTopLeft(find.byType(FrnduSheet)).dy;
  await expectParity(t, frame, masks: [Rect.fromLTWH(0, 0, 390, sheetTop)]);
}

void main() {
  const harassment = ReportReason.harassment;
  group('39 Report Sheet', () {
    testWidgets('No-Reason', (t) => _frame(t, '39_Report-Sheet_No-Reason', const ReportState(target: _priya)));
    testWidgets(
      'Reason-Selected',
      (t) => _frame(t, '39_Report-Sheet_Reason-Selected', const ReportState(target: _priya, reason: harassment)),
    );
    testWidgets(
      'Screenshot-Uploading',
      (t) => _frame(
        t,
        '39_Report-Sheet_Screenshot-Uploading',
        ReportState(target: _priya, reason: harassment, shot: ShotUploading(Uint8List(0), 38 / 64)),
      ),
    );
    testWidgets(
      'Submitting',
      (t) => _frame(
        t,
        '39_Report-Sheet_Submitting',
        const ReportState(target: _priya, reason: harassment, phase: ReportPhase.submitting),
      ),
    );
    testWidgets(
      'Success',
      (t) => _frame(
        t,
        '39_Report-Sheet_Success',
        const ReportState(target: _priya, phase: ReportPhase.done, caseId: 'RPT-20481'),
      ),
    );
    testWidgets(
      'Error',
      (t) => _frame(
        t,
        '39_Report-Sheet_Error',
        const ReportState(target: _priya, reason: harassment, phase: ReportPhase.failed),
      ),
    );
    testWidgets(
      'Offline',
      (t) => _frame(t, '39_Report-Sheet_Offline', const ReportState(target: _priya, reason: harassment), online: false),
    );
  });
}
