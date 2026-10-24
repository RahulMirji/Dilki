@Tags(['parity'])
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/features/account/restricted/account_restricted_controller.dart';
import 'package:frndu_mobile/features/account/restricted/account_restricted_view.dart';
import 'package:frndu_mobile/features/account/restricted/data/restriction.dart';
import 'package:frndu_mobile/features/account/strike/data/strike_models.dart';
import 'package:frndu_mobile/features/account/strike/strike_notice_controller.dart';
import 'package:frndu_mobile/features/account/strike/strike_notice_view.dart';

import '../support/frame_harness.dart';

// Test fixtures (sample data lives only under test/), as the frames show them.
final _restrictedAt = DateTime(2026, 10, 10, 9, 30);
final _suspendedUntil = DateTime(2026, 10, 17);
final _now = DateTime(2026, 10, 10, 9, 41); // 6 days 14 hours before the suspension ends
final _callAt = DateTime(2026, 10, 9, 21, 41);
final _expiresAt = DateTime(2027, 1, 7, 21, 41);

/// The flagged content of Strike-2-Thumbnail: the frame's portrait illustration
/// (`illus.portrait(195, 180, 56, 'girl', CTINT)`), rendered by Chrome at 3x without the blur;
/// the view blurs it like the frame does.
final _thumbnail = FileImage(File('test/fixtures/strike/flagged_thumbnail.png'));

/// Loads [_thumbnail] into the image cache with real IO. A file image first resolved inside
/// the test's fake-async zone never finishes loading.
Future<void> _cacheThumbnail(WidgetTester tester) => tester.runAsync(() {
  final loaded = Completer<void>();
  _thumbnail
      .resolve(ImageConfiguration.empty)
      .addListener(
        ImageStreamListener((_, _) => loaded.complete(), onError: (Object e, _) => loaded.completeError(e)),
      );
  return loaded.future;
});

Widget _scaffold(Widget child) => Scaffold(resizeToAvoidBottomInset: false, body: child);

void _noop() {}

Widget _restricted(RestrictionKind kind) => _scaffold(
  AccountRestrictedView(
    state: RestrictedReady(
      Restriction(
        kind: kind,
        reason: RestrictionReason.inappropriateContent,
        referenceId: 'MOD-55120',
        restrictedAt: _restrictedAt,
        suspendedUntil: kind == RestrictionKind.banned ? null : _suspendedUntil,
      ),
    ),
    now: _now,
    onSupport: _noop,
    onGuidelines: _noop,
    onLogOut: _noop,
    onRetry: _noop,
  ),
);

Widget _strike(StrikeLevel level, StrikeConsequence consequence, {bool thumbnail = false, bool acknowledging = false}) =>
    _scaffold(
      StrikeNoticeView(
        state: StrikeShown(
          PendingStrike(
            id: 'STR-1',
            level: level,
            violation: StrikeViolation.inappropriateContent,
            callAt: _callAt,
            expiresAt: _expiresAt,
            consequence: consequence,
            thumbnailUrl: thumbnail ? 'https://cdn.example/flagged.png' : null,
          ),
          acknowledging: acknowledging,
        ),
        thumbnail: thumbnail ? _thumbnail : null,
        onAcknowledge: _noop,
        onGuidelines: _noop,
        onAppeal: _noop,
        onRetry: _noop,
      ),
    );

void main() {
  group('56 Account Restricted', () {
    testWidgets('Suspended-Temporary', (t) async {
      await pumpFrame(t, _restricted(RestrictionKind.suspended));
      await expectParity(t, '56_Account-Restricted_Suspended-Temporary');
    });
    testWidgets('Suspended-Host', (t) async {
      await pumpFrame(t, _restricted(RestrictionKind.suspendedHost));
      await expectParity(t, '56_Account-Restricted_Suspended-Host');
    });
    testWidgets('Banned-Permanent', (t) async {
      await pumpFrame(t, _restricted(RestrictionKind.banned));
      await expectParity(t, '56_Account-Restricted_Banned-Permanent');
    });
  });

  group('57 Strike Notice', () {
    testWidgets('Warning', (t) async {
      await pumpFrame(t, _strike(const StrikeWarning(), const NoPenalty()));
      await expectParity(t, '57_Strike-Notice_Warning');
    });
    testWidgets('Strike-1', (t) async {
      await pumpFrame(t, _strike(const NumberedStrike(1, 3), const LessInSearch(3)));
      await expectParity(t, '57_Strike-Notice_Strike-1');
    });
    testWidgets('Strike-2-Thumbnail', (t) async {
      await _cacheThumbnail(t);
      await pumpFrame(t, _strike(const NumberedStrike(2, 3), const LessVisible(7), thumbnail: true));
      await expectParity(t, '57_Strike-Notice_Strike-2-Thumbnail');
    });
    testWidgets('Final-Warning', (t) async {
      await pumpFrame(t, _strike(const FinalStrikeWarning(), const SuspensionNext()));
      await expectParity(t, '57_Strike-Notice_Final-Warning');
    });
    testWidgets('Acknowledging', (t) async {
      await pumpFrame(t, _strike(const NumberedStrike(1, 3), const LessInSearch(3), acknowledging: true));
      await expectParity(t, '57_Strike-Notice_Acknowledging');
    });
  });
}
