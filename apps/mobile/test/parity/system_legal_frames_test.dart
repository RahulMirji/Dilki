@Tags(['parity'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/legal/data/legal_models.dart';
import 'package:dilki_mobile/features/legal/legal_controller.dart';
import 'package:dilki_mobile/features/legal/legal_view.dart';
import 'package:dilki_mobile/features/system/soft_update.dart';
import 'package:dilki_mobile/features/system/system_state_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/feedback/offline_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

// Test fixtures (sample data lives only under test/): the documents the frames draw, as
// GET /legal/{type} would send them, and the 64 values of the frames.
LegalDocument _doc(String name) =>
    LegalDocument.fromJson(jsonDecode(File('test/fixtures/legal/$name.json').readAsStringSync()));
final _terms = _doc('terms_en');
final _termsHindi = _doc('terms_hi');
final _privacy = _doc('privacy_en');
const _errorCode = 'E-5021';
const _maintenanceMessage = "We're making Dilki better";
final _maintenanceEta = DateTime(2026, 10, 21, 14, 30);

/// The frames draw the reading progress as `(scroll + 600) / 1300` of a nominal document
/// (`s68()`); the screen computes the real share (`readingProgress`), so the view gets the
/// frames' values here.
double _nominalProgress(double scroll) => (scroll + 600) / 1300;

void _noop() {}

Widget _scaffold(Widget child) => Scaffold(resizeToAvoidBottomInset: false, body: child);

/// 13 Home (UI Phase 2) stands behind the Soft-Update-Sheet and the Offline-Banner in the
/// frames; it is not built yet, so the background alone stands in and the feed is masked.
const _homeBehind = SizedBox.expand(child: DilkiBackground());

Widget _legal({
  LegalContent? content,
  String? title,
  bool blocking = false,
  String language = 'en',
  bool large = false,
  double progress = 600 / 1300,
  ScrollController? scroll,
  bool agreed = false,
}) {
  final en = lookupAppLocalizations(const Locale('en'));
  return _scaffold(
    LegalView(
      title: title ?? (blocking ? en.legalUpdatedTitle : en.legalTitleTerms),
      blocking: blocking,
      language: language,
      large: large,
      content: content ?? LegalReady(_terms),
      progress: progress,
      scrollController: scroll ?? ScrollController(),
      agreed: agreed,
      onBack: _noop,
      onLanguage: (_) {},
      onTextSize: (_) {},
      onRetry: _noop,
      onOpenInBrowser: _noop,
      onAgree: blocking ? (_) {} : null,
      onAccept: blocking && agreed ? _noop : null,
    ),
  );
}

Future<void> _scrolled(WidgetTester t, ScrollController scroll, double offset) async {
  scroll.jumpTo(offset);
  await t.pump();
}

void main() {
  group('64 System States', () {
    Future<void> center(WidgetTester t, String frame, SystemStateUi state) async {
      await pumpFrame(
        t,
        _scaffold(
          SystemStateView(
            state: state,
            onRetry: _noop,
            onOpenSettings: _noop,
            onCopyCode: _noop,
            onUpdate: _noop,
            onContactSupport: _noop,
          ),
        ),
      );
      await expectParity(t, frame);
    }

    testWidgets('No-Internet', (t) => center(t, '64_System-States_No-Internet', const NoInternetUi()));
    testWidgets('Retrying', (t) => center(t, '64_System-States_Retrying', const NoInternetUi(retrying: true)));
    testWidgets(
      'Server-Error',
      (t) => center(t, '64_System-States_Server-Error', const ServerErrorUi(code: _errorCode)),
    );
    testWidgets(
      'Maintenance',
      (t) => center(
        t,
        '64_System-States_Maintenance',
        MaintenanceUi(message: _maintenanceMessage, eta: _maintenanceEta, retryEvery: const Duration(seconds: 30)),
      ),
    );
    testWidgets('Force-Update', (t) => center(t, '64_System-States_Force-Update', const ForceUpdateUi()));
    testWidgets(
      'Region-Unavailable',
      (t) => center(t, '64_System-States_Region-Unavailable', const RegionUnavailableUi()),
    );

    testWidgets('Soft-Update-Sheet', (t) async {
      await pumpFrame(
        t,
        _scaffold(
          Stack(
            fit: StackFit.expand,
            children: [
              _homeBehind,
              ColoredBox(color: AppColors.scrim),
              const Align(
                alignment: Alignment.bottomCenter,
                child: SoftUpdateSheetView(onUpdate: _noop, onNotNow: _noop),
              ),
            ],
          ),
        ),
      );
      // Masked (test/parity/README.md, "Phase 2 home"): the 13 Home feed behind the scrim, from
      // its header down to the sheet, and the third host card in the sheet's top right corner.
      await expectParity(
        t,
        '64_System-States_Soft-Update-Sheet',
        masks: const [Rect.fromLTWH(0, 47, 390, 497), Rect.fromLTWH(366, 544, 24, 24)],
      );
    });

    testWidgets('Offline-Banner', (t) async {
      await pumpFrame(
        t,
        _scaffold(const OfflineOverlay(message: "You're offline. Showing saved hosts.", child: _homeBehind)),
        overrides: [onlineProvider.overrideWithValue(const AsyncData(false))],
      );
      // The banner is 13 Home's own copy (its ARB key comes with UI Phase 2). Masked
      // (test/parity/README.md, "Phase 2 home"): the home header (avatar, diamond pill) and
      // the feed, Quick Match and tab bar under the banner.
      await expectParity(
        t,
        '64_System-States_Offline-Banner',
        masks: const [Rect.fromLTWH(0, 47, 390, 56), Rect.fromLTWH(0, 171, 390, 673)],
      );
    });
  });

  group('68 Legal Viewer', () {
    testWidgets('Default', (t) async {
      await pumpFrame(t, _legal());
      await expectParity(t, '68_Legal-Viewer_Default');
    });
    testWidgets('Scrolled', (t) async {
      final scroll = ScrollController();
      await pumpFrame(t, _legal(scroll: scroll, progress: _nominalProgress(420)));
      await _scrolled(t, scroll, 420);
      await expectParity(t, '68_Legal-Viewer_Scrolled');
    });
    testWidgets('Large-Text', (t) async {
      // The system text size at the app's cap (1.3) starts the viewer at Large; the rest of
      // the screen stays at the frames' size.
      await pumpFrame(
        t,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: _legal(large: true),
          ),
        ),
      );
      await expectParity(t, '68_Legal-Viewer_Large-Text');
    });
    testWidgets('Hindi', (t) async {
      await pumpFrame(t, _legal(language: 'hi', content: LegalReady(_termsHindi)));
      await expectParity(t, '68_Legal-Viewer_Hindi');
    });
    testWidgets('Privacy-Policy', (t) async {
      final en = lookupAppLocalizations(const Locale('en'));
      await pumpFrame(t, _legal(title: en.legalTitlePrivacy, content: LegalReady(_privacy)));
      await expectParity(t, '68_Legal-Viewer_Privacy-Policy');
    });
    testWidgets('Loading', (t) async {
      await pumpFrame(t, _legal(content: const LegalLoading(), progress: 0));
      // Masked (API content rendered differently on purpose): the frame draws the loaded
      // document's title, version line and progress while the body loads; the app gets them
      // with the document, so they are empty until GET /legal/{type} answers.
      await expectParity(
        t,
        '68_Legal-Viewer_Loading',
        masks: const [Rect.fromLTWH(24, 117, 342, 56), Rect.fromLTWH(0, 103, 180, 3)],
      );
    });
    testWidgets('Offline-Cached', (t) async {
      await pumpFrame(t, _legal(content: LegalReady(_terms, saved: true)));
      await expectParity(t, '68_Legal-Viewer_Offline-Cached');
    });
    testWidgets('Blocking-Unchecked', (t) async {
      await pumpFrame(t, _legal(blocking: true));
      await expectParity(t, '68_Legal-Viewer_Blocking-Unchecked');
    });
    testWidgets('Blocking-Checked', (t) async {
      final scroll = ScrollController();
      await pumpFrame(t, _legal(blocking: true, agreed: true, scroll: scroll, progress: _nominalProgress(300)));
      await _scrolled(t, scroll, 300);
      await expectParity(t, '68_Legal-Viewer_Blocking-Checked');
    });
  });
}
