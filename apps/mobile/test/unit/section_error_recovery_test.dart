import 'dart:typed_data';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/features/chat/list/chat_list_controller.dart';
import 'package:dilki_mobile/features/chat/list/chat_list_view.dart';
import 'package:dilki_mobile/features/host_onboarding/status/host_status_views.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_view.dart';
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_controller.dart';
import 'package:dilki_mobile/features/settings/about/about_controller.dart';
import 'package:dilki_mobile/features/settings/about/about_view.dart';
import 'package:dilki_mobile/features/settings/notifications/notification_prefs_controller.dart';
import 'package:dilki_mobile/features/settings/notifications/notification_prefs_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

void noop() {}

class _FailedUploader extends Uploader {
  _FailedUploader(this.failure) : super(UploadsApi(Dio(), Dio()));
  final AppFailure failure;
  @override
  Future<UploadStatus> upload({
    required UploadPurpose purpose,
    required Uint8List bytes,
    required String contentType,
    void Function(double)? onProgress,
  }) async => throw failure;
}

void main() {
  final l = lookupAppLocalizations(const Locale('en'));
  for (final failure in <AppFailure>[
    const NetworkFailure(timedOut: true),
    const ApiFailure(status: 503, code: 'UNAVAILABLE'),
    const ApiFailure(status: 404, code: 'MISSING'),
  ]) {
    for (final area in ['about', 'notifications', 'leaderboard', 'verification', 'requests', 'notices']) {
      testWidgets('$area preserves $failure in its rendered recovery state', (t) async {
        var retries = 0;
        final search = TextEditingController();
        final focus = FocusNode();
        addTearDown(search.dispose);
        addTearDown(focus.dispose);
        final Widget view = switch (area) {
          'about' => AboutView(
            state: AboutFailed(failure),
            version: '1.0.0',
            buildNumber: '2001',
            canRate: false,
            toast: null,
            onBack: noop,
            onCheckUpdate: noop,
            onUpdate: null,
            onLegal: (_) {},
            onLicences: noop,
            onRate: noop,
            onCopyDiagnostic: noop,
            onRetry: () => retries++,
          ),
          'notifications' => NotificationPrefsView(
            state: NotifPrefsFailed(failure),
            osNotificationsOff: false,
            online: true,
            toast: null,
            onBack: noop,
            onOpenSettings: noop,
            onToggle: (_, _) {},
            onFrequency: (_) {},
            onQuietHours: noop,
            onRetry: () => retries++,
          ),
          'leaderboard' => LeaderboardView(
            state: LeaderboardFailed(failure),
            image: (_) => null,
            onRetry: () => retries++,
            onRefresh: () async {},
          ),
          'verification' => UnavailableStatusView(
            failure: failure,
            online: true,
            onRetry: () => retries++,
            onSignOut: noop,
          ),
          _ => ChatListView(
            state: ChatListState(
              host: area == 'requests',
              tab: area == 'requests' ? ChatListTab.requests : ChatListTab.notices,
              query: '',
              chats: const PagedLoading(),
              notices: PagedFailed(failure),
              requests: RequestsFailed(failure),
            ),
            deviceOnline: true,
            now: DateTime(2026, 12, 3),
            image: (_) => null,
            searchController: search,
            searchFocus: focus,
            onQuery: (_) {},
            onTab: (_) {},
            onChat: (_) {},
            onSwipe: (_) {},
            onMute: (_) {},
            onDelete: (_) {},
            onAccept: (_) {},
            onDecline: (_) {},
            onTurnOn: noop,
            onExplore: noop,
            onRetry: () => retries++,
            onRefresh: () async {},
            onNearEnd: noop,
          ),
        };
        await pumpFrame(t, Scaffold(body: view));
        final copy = FailureMessage.resolve(l, title: 'Task', failure: failure);
        if (area != 'verification') {
          final parent = t.getRect(find.byType(FailureStateRegion));
          final card = t.getRect(find.byType(FailureStateCard));
          if (card.height + 48 <= parent.height) {
            expect(card.center.dx, closeTo(parent.center.dx, 0.1));
            expect(card.center.dy, closeTo(parent.center.dy, 0.1));
          }
        }

        expect(find.text(copy.body), findsOneWidget);
        if (area == 'requests') expect(find.text(l.chatRequestsLoadFailedTitle), findsOneWidget);
        if (area == 'notices') expect(find.text(l.chatNoticesLoadFailedTitle), findsOneWidget);
        final retry = find.byWidgetPredicate(
          (w) => w is DilkiButton && w.onPressed != null && w.kind == DilkiButtonKind.primary,
        );
        if (copy.retryable) {
          await t.ensureVisible(retry.first);
          await t.tap(retry.first);
          expect(retries, 1);
        } else {
          expect(retries, 0);
        }
        expect(t.takeException(), isNull);
      });
    }
  }

  for (final failure in <AppFailure>[
    const NetworkFailure(timedOut: true),
    const ApiFailure(status: 503, code: 'UNAVAILABLE'),
    const CancelledFailure(),
  ]) {
    test('onboarding photo retains $failure and the prior avatar', () async {
      final c = ProviderContainer(overrides: [uploaderProvider.overrideWithValue(_FailedUploader(failure))]);
      addTearDown(c.dispose);
      c.listen(basicProfileControllerProvider, (_, _) {});
      final ctrl = c.read(basicProfileControllerProvider.notifier);
      final bytes = Uint8List.fromList([1, 2, 3]);
      ctrl.seedDefaultPreset(bytes, 'v1-male-01');
      await ctrl.uploadAvatar(bytes);
      final s = c.read(basicProfileControllerProvider);
      expect(s.avatar, isA<AvatarPreset>());
      expect(s.failure, failure is CancelledFailure ? isNull : same(failure));
      expect(s.failed, failure is! CancelledFailure);
    });
  }
}
