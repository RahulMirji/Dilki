import 'dart:io';

import 'package:dilki_mobile/features/payouts/data/kyc_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:dilki_mobile/features/payouts/kyc/kyc_controller.dart';
import 'package:dilki_mobile/features/payouts/kyc/kyc_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/success_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import '../support/frame_harness.dart';

KycInfo _info(KycStatus status) => KycInfo(
  status: status,
  reason: status == KycStatus.rejected ? KycReason.documentUnclear : null,
  identity: KycStepState.done,
  payout: KycStepState.done,
  review: status == KycStatus.verified ? KycStepState.done : KycStepState.current,
  panMasked: '*****1234A',
  name: null,
  payoutMethod: const PayoutMethodSummary(type: PayoutMethodType.bank, last4: '1234'),
  timeline: [
    KycEvent(kind: KycEventKind.submitted, state: KycEventState.done, at: DateTime(2026, 12, 10, 18, 28)),
    if (status == KycStatus.verified)
      KycEvent(kind: KycEventKind.approved, state: KycEventState.done, at: DateTime(2026, 12, 10, 18, 29)),
  ],
  revision: 1,
);

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    for (final compact in [false, true]) {
      for (final status in [KycStatus.inReview, KycStatus.verified, KycStatus.rejected]) {
        testWidgets('KYC ${status.name}, ${locale.languageCode}, compact=$compact preserves the approved layout', (
          t,
        ) async {
          var acted = 0, earnings = 0;
          await pumpFrame(
            t,
            Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(compact ? 1.4 : 1)),
                child: Scaffold(
                  body: KycView(
                    state: KycLoaded(_info(status)),
                    deviceOnline: true,
                    onBack: () {},
                    onAct: () => acted++,
                    onEarnings: () => earnings++,
                    onSupport: null,
                    onRetry: () {},
                  ),
                ),
              ),
            ),
            locale: locale,
            size: compact ? const Size(320, 740) : const Size(390, 844),
          );
          await t.pumpAndSettle();
          final l = AppLocalizations.of(t.element(find.byType(KycView)));
          final card = find.byKey(const ValueKey('kyc-status-card'));
          expect(find.text(l.payoutTestNotice), findsNothing);
          expect(find.text(l.kycTimeline), findsNothing);
          expect(find.descendant(of: card, matching: find.text(l.kycEventSubmitted)), findsOneWidget);
          expect(find.text('*****1234A'), findsOneWidget);
          final stepper = t.getRect(find.byKey(const ValueKey('kyc-stepper')));
          final screen = t.getSize(find.byType(KycView));
          expect((stepper.center.dx - screen.width / 2).abs(), lessThanOrEqualTo(0.5));
          final centers = [for (var n = 1; n <= 3; n++) t.getCenter(find.byKey(ValueKey('kyc-step-$n'))).dx];
          expect(centers[1] - centers[0], closeTo(centers[2] - centers[1], 0.5));
          expect(centers[2] - centers[0], lessThanOrEqualTo(200));
          switch (status) {
            case KycStatus.inReview:
              expect(find.descendant(of: card, matching: find.text(l.kycReviewInProgress)), findsOneWidget);
              expect(find.byType(DilkiButton), findsNothing);
              expect(find.byType(SuccessMark), findsNothing);
            case KycStatus.verified:
              expect(find.byType(SuccessMark), findsOneWidget);
              expect(find.descendant(of: card, matching: find.text(l.kycVerificationComplete)), findsOneWidget);
              await t.ensureVisible(find.text(l.kycBackToEarnings));
              await t.pumpAndSettle();
              await t.tap(find.text(l.kycBackToEarnings));
              expect(earnings, 1);
              expect(acted, 0);
            case KycStatus.rejected:
              expect(find.descendant(of: card, matching: find.text(l.kycRejectedDocumentBody)), findsOneWidget);
              expect(find.descendant(of: card, matching: find.text(l.kycChangesRequested)), findsOneWidget);
              await t.ensureVisible(find.text(l.kycReuploadDocument));
              await t.pumpAndSettle();
              await t.tap(find.text(l.kycReuploadDocument));
              expect(acted, 1);
              expect(earnings, 0);
            default:
              fail('Unexpected fixture state');
          }
          if (!compact && locale.languageCode == 'en' && status != KycStatus.inReview) {
            // The reference phone shows the complete action above the home-indicator safe area.
            final scrollable = t.state<ScrollableState>(find.byType(Scrollable).first);
            scrollable.position.jumpTo(0);
            await t.pumpAndSettle();
            final button = t.getRect(find.byType(DilkiButton));
            expect(button.bottom, lessThanOrEqualTo(844 - 34 - 16));
          }
          expect(t.takeException(), isNull);
          final preview = Platform.environment['KYC_DESIGN_PREVIEW_DIR'];
          if (preview != null && locale.languageCode == 'en' && !compact) {
            // Return to the top before capturing; this never mutates a real account.
            final scrollable = t.state<ScrollableState>(find.byType(Scrollable).first);
            scrollable.position.jumpTo(0);
            await t.pumpAndSettle();
            final frame = await captureFrame(t);
            await t.runAsync(() async {
              await Directory(preview).create(recursive: true);
              await File('$preview/${status.name}.png').writeAsBytes(image.encodePng(frame));
            });
          }
        });
      }
    }
  }
}
