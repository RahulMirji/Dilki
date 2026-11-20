@Tags(['parity'])
library;

import 'dart:io';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/account/restore/account_restore_view.dart';
import 'package:dilki_mobile/features/account/restore/data/account_deletion.dart';
import 'package:dilki_mobile/features/account/underage/underage_blocked_view.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/camera/live_camera.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/camera_off_dialog.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/live_photo_controller.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/live_photo_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

// Test fixtures (sample data lives only under test/).
final _deletion = AccountDeletion(
  deleteAt: DateTime.utc(2026, 10, 21, 12),
  daysLeft: 12,
  diamondBalance: 1250,
  approvedHost: false,
  pendingWithdrawals: null,
  canRestore: true,
);
final _hostDeletion = AccountDeletion(
  deleteAt: DateTime.utc(2026, 10, 21, 12),
  daysLeft: 12,
  diamondBalance: 1250,
  approvedHost: true,
  pendingWithdrawals: '₹ 1,400',
  canRestore: true,
);
final _lastDay = AccountDeletion(
  deleteAt: DateTime.utc(2026, 10, 21, 12),
  daysLeft: 1,
  diamondBalance: 1250,
  approvedHost: false,
  pendingWithdrawals: null,
  canRestore: true,
);

/// The sentence the 06.1 Long-Text frame adds to the copy (a stress test, not product copy).
const _longTextExtra = ' We may ask you to confirm your age before you can continue.';

/// The sample selfie the 06A frames show (design img/rohan.jpg): the Intro example, the
/// camera feed and the captured photo.
final _selfie = File('test/fixtures/photos/rohan.jpg').readAsBytesSync();

Widget _scaffold(Widget child) => Scaffold(resizeToAvoidBottomInset: false, body: child);

void _noop() {}

void main() {
  group('03A Account Restore', () {
    Future<void> restore(
      WidgetTester t,
      String frame, {
      AccountDeletion? deletion,
      RestoreBanner? banner,
      bool limitReached = false,
      bool restoring = false,
      bool restoreEnabled = true,
      double scroll = 0,
      List<Rect> masks = const [],
    }) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await pumpFrame(
        t,
        _scaffold(
          AccountRestoreView(
            deletion: deletion ?? _deletion,
            loading: false,
            banner: banner,
            limitReached: limitReached,
            restoring: restoring,
            onRestore: restoreEnabled ? _noop : null,
            onContinueDeletion: _noop,
            onContactSupport: _noop,
            scrollController: controller,
          ),
        ),
      );
      if (scroll > 0) {
        controller.jumpTo(scroll);
        await t.pump();
      }
      await expectParity(t, frame, masks: masks);
    }

    // The generator scrolls the content by 110 / 150 / 170 px under a fixed clip. Below a top
    // banner the app's content starts under the banner (86 px lower), so the same picture
    // is the offset plus 86.
    const bannerScroll = 170.0 + 86;

    testWidgets('Default', (t) => restore(t, '03A_Account-Restore_Default'));
    testWidgets('Default-Scrolled', (t) => restore(t, '03A_Account-Restore_Default-Scrolled', scroll: 110));
    testWidgets(
      'Host-Account',
      (t) => restore(t, '03A_Account-Restore_Host-Account', deletion: _hostDeletion, scroll: 110),
    );
    testWidgets(
      'Last-Day',
      (t) => restore(
        t,
        '03A_Account-Restore_Last-Day',
        deletion: _lastDay,
        // Deviation: the frame's calendar keeps the generator's fixed "12" (hero_calendar()
        // draws it on every frame) while the line below says "Last day"; the app draws the
        // API's day count, 1. Only that number is masked.
        masks: const [Rect.fromLTRB(168, 144, 222, 182)],
      ),
    );
    testWidgets(
      'Restoring',
      (t) => restore(t, '03A_Account-Restore_Restoring', restoring: true, restoreEnabled: false, scroll: 110),
    );
    testWidgets(
      'Restore-Limit-Reached',
      (t) => restore(
        t,
        '03A_Account-Restore_Restore-Limit-Reached',
        limitReached: true,
        restoreEnabled: false,
        scroll: 150,
      ),
    );
    testWidgets(
      'Error',
      (t) => restore(t, '03A_Account-Restore_Error', banner: RestoreBanner.error, scroll: bannerScroll),
    );
    testWidgets(
      'Offline',
      (t) => restore(
        t,
        '03A_Account-Restore_Offline',
        banner: RestoreBanner.offline,
        restoreEnabled: false,
        scroll: bannerScroll,
      ),
    );
  });

  group('06.1 Under-18 Blocked', () {
    Future<void> blocked(WidgetTester t, String frame, {Locale locale = const Locale('en'), String extra = ''}) async {
      final l = lookupAppLocalizations(locale);
      await pumpFrame(
        t,
        _scaffold(
          UnderageBlockedView(
            message: '${l.underageMessage}$extra',
            onReadPolicy: _noop,
            onContactSupport: _noop,
            onLogOut: _noop,
          ),
        ),
        locale: locale,
      );
      await expectParity(t, frame);
    }

    testWidgets('Default', (t) => blocked(t, '06.1_Under-18-Blocked_Default'));
    testWidgets('Hindi', (t) => blocked(t, '06.1_Under-18-Blocked_Hindi', locale: const Locale('hi')));
    testWidgets('Long-Text', (t) => blocked(t, '06.1_Under-18-Blocked_Long-Text', extra: _longTextExtra));
  });

  group('06A Live Photo', () {
    Widget view(
      LivePhotoStep step, {
      bool feed = false,
      FacePresence face = FacePresence.unknown,
      bool shutterEnabled = false,
      double progress = 0,
    }) => LivePhotoView(
      step: step,
      introPhoto: MemoryImage(_selfie),
      preview: feed ? Image.memory(_selfie, fit: BoxFit.cover, filterQuality: FilterQuality.high) : null,
      photo: step == LivePhotoStep.intro || step == LivePhotoStep.camera ? null : MemoryImage(_selfie),
      face: face,
      shutterEnabled: shutterEnabled,
      progress: progress,
      skipping: false,
      onBack: step == LivePhotoStep.uploading ? null : _noop,
      onTakeLivePhoto: _noop,
      onSkip: _noop,
      onShutter: _noop,
      onUsePhoto: _noop,
      onRetake: _noop,
      onTryAgain: _noop,
    );

    Future<void> live(WidgetTester t, String frame, Widget child, {List<Rect> masks = const []}) async {
      await pumpFrame(t, _scaffold(child));
      await expectParity(t, frame, masks: masks);
    }

    testWidgets('Intro', (t) => live(t, '06A_Live-Photo_Intro', view(LivePhotoStep.intro)));
    testWidgets(
      'Camera',
      (t) => live(
        t,
        '06A_Live-Photo_Camera',
        view(LivePhotoStep.camera, feed: true, face: FacePresence.found, shutterEnabled: true),
      ),
    );
    testWidgets(
      'No-Face',
      (t) => live(t, '06A_Live-Photo_No-Face', view(LivePhotoStep.camera, face: FacePresence.missing)),
    );
    testWidgets('Review', (t) => live(t, '06A_Live-Photo_Review', view(LivePhotoStep.review)));
    testWidgets('Uploading', (t) => live(t, '06A_Live-Photo_Uploading', view(LivePhotoStep.uploading, progress: 0.6)));
    testWidgets('Upload-Failed', (t) => live(t, '06A_Live-Photo_Upload-Failed', view(LivePhotoStep.failed)));
    testWidgets(
      'Permission-Denied',
      (t) => live(
        t,
        '06A_Live-Photo_Permission-Denied',
        // The dialog route over the camera step: scrim, then the dialog (as showDilkiDialog draws it).
        Stack(
          fit: StackFit.expand,
          children: [
            view(LivePhotoStep.camera),
            ColoredBox(color: AppColors.scrim),
            const CameraOffDialog(onOpenSettings: _noop, onNotNow: _noop),
          ],
        ),
        // Deviation: the frame draws the camera feed (and the Face found pill, hidden by the
        // dialog) behind the dialog; with the camera permission off the app has no feed, so
        // the viewfinder is empty there. The part of the feed above the dialog is masked.
        masks: const [Rect.fromLTRB(65, 199, 325, 262)],
      ),
    );
  });
}
