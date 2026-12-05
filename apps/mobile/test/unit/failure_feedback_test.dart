import 'dart:io';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/frame_harness.dart';

Finder button(String label) => find.byWidgetPredicate((w) => w is DilkiButton && w.label == label);

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  test('failures keep their cause without exposing server or storage details', () {
    final causes = <(AppFailure, FailureKind, String)>[
      (const NetworkFailure(), FailureKind.connection, en.failureConnectionBody),
      (const NetworkFailure(timedOut: true), FailureKind.timeout, en.failureTimeoutBody),
      (
        const ApiFailure(status: 503, code: 'UNAVAILABLE', message: 'private stack trace'),
        FailureKind.server,
        en.failureServerBody,
      ),
      (const ApiFailure(status: 404, code: 'MISSING'), FailureKind.unavailable, en.failureUnavailableBody),
      (const ApiFailure(status: 403, code: 'FORBIDDEN'), FailureKind.forbidden, en.failureForbiddenBody),
      (const ApiFailure(status: 401, code: 'EXPIRED'), FailureKind.unauthorized, en.failureSessionBody),
      (const ApiFailure(status: 422, code: 'INVALID'), FailureKind.validation, en.failureValidationBody),
      (const SecurityFailure(), FailureKind.security, en.failureSecureBody),
      (const StorageFailure('private keychain detail'), FailureKind.storage, en.failureStorageBody),
      (const ConfigurationFailure(), FailureKind.configuration, en.failureConfigurationBody),
      (const ContractFailure('private response field'), FailureKind.unexpected, en.failureUnexpectedBody),
    ];
    for (final (failure, kind, body) in causes) {
      final copy = FailureMessage.resolve(en, title: 'Profile couldn’t load', failure: failure, online: true);
      expect(copy.kind, kind);
      expect(copy.body, body);
      expect(copy.description, isNot(contains('private')));
    }
    expect(
      FailureMessage.resolve(en, title: 'Profile', failure: const NetworkFailure(), online: false).kind,
      FailureKind.offline,
    );
    expect(
      FailureMessage.resolve(en, title: 'Profile', failure: const CancelledFailure(), online: false).body,
      isEmpty,
    );
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('error recovery fits small screens with large ${locale.languageCode} text', (t) async {
      final l = lookupAppLocalizations(locale);
      var retries = 0;
      var backs = 0;
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpFrame(
        t,
        Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: FailureStateCard(
                title: l.hostsProfileLoadFailedTitle,
                failure: const NetworkFailure(timedOut: true),
                online: true,
                onRetry: () => retries++,
                onBack: () => backs++,
              ),
            ),
          ),
        ),
        locale: locale,
        size: const Size(320, 568),
      );
      expect(find.text(l.failureTimeoutBody), findsOneWidget);
      await t.ensureVisible(button(l.systemRetry));
      await t.tap(button(l.systemRetry));
      await t.ensureVisible(button(l.back));
      await t.tap(button(l.back));
      expect(retries, 1);
      expect(backs, 1);
      expect(t.takeException(), isNull);
    });

    testWidgets('toast recovery text wraps without truncation in ${locale.languageCode}', (t) async {
      final l = lookupAppLocalizations(locale);
      await pumpFrame(
        t,
        Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: DilkiToast(message: l.editProfilePhotoFailed),
            ),
          ),
        ),
        locale: locale,
        size: const Size(320, 568),
      );
      final copy = t.widget<FText>(find.descendant(of: find.byType(DilkiToast), matching: find.byType(FText)));
      expect(copy.maxLines, isNull);
      expect(copy.overflow, isNot(TextOverflow.ellipsis));
      expect(t.getSize(find.byType(DilkiToast)).height, greaterThanOrEqualTo(48));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('terminal failures have Back without a pointless retry', (t) async {
    var backs = 0;
    await pumpFrame(
      t,
      Scaffold(
        body: FailureStateCard(
          title: en.hostsProfileLoadFailedTitle,
          failure: const ApiFailure(status: 404, code: 'MISSING'),
          onRetry: () {},
          onBack: () => backs++,
        ),
      ),
    );
    expect(button(en.systemRetry), findsNothing);
    await t.tap(button(en.back));
    expect(backs, 1);
  });

  testWidgets('Retry-After counts down, updates on resume, and never auto-retries', (t) async {
    var now = DateTime(2026, 12, 3, 19);
    var calls = 0;
    const failure = ApiFailure(status: 429, code: 'RATE_LIMITED', retryAfter: Duration(seconds: 4));
    await pumpFrame(
      t,
      Scaffold(
        body: FailureStateCard(
          title: en.hostsProfileLoadFailedTitle,
          failure: failure,
          clock: () => now,
          onRetry: () => calls++,
        ),
      ),
    );
    final waiting = button(en.failureRetryIn('00:04'));
    expect(t.widget<DilkiButton>(waiting).onPressed, isNull);
    await t.tap(waiting);
    expect(calls, 0);
    now = now.add(const Duration(seconds: 5));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(calls, 0);
    await t.tap(button(en.systemRetry));
    expect(calls, 1);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('cancellation is silent and does not show an error card', (t) async {
    await pumpFrame(
      t,
      const Scaffold(
        body: FailureStateCard(title: 'Cancelled', failure: CancelledFailure()),
      ),
    );
    expect(find.text('Cancelled'), findsNothing);
  });

  testWidgets('capture shared recovery design', (t) async {
    final output = Platform.environment['DILKI_ERROR_PREVIEW'];
    await pumpFrame(
      t,
      Scaffold(
        body: Container(
          color: const Color(0xffFFF5D7),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: FailureStateCard(
                title: en.hostsProfileLoadFailedTitle,
                failure: const NetworkFailure(timedOut: true),
                onRetry: () {},
                onBack: () {},
              ),
            ),
          ),
        ),
      ),
    );
    if (output != null) {
      final file = File('$output/shared-timeout.png');
      await file.parent.create(recursive: true);
      file.writeAsBytesSync(img.encodePng(await captureFrame(t)));
    }
  });
}
