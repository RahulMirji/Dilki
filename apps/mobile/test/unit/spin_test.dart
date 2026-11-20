import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/wallet/spin/data/spin_repository.dart';
import 'package:dilki_mobile/features/wallet/spin/spin_wheel_popup.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/art/prize_wheel.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

class _Server implements HttpClientAdapter {
  _Server(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    last = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Server s) => Dio(BaseOptions(baseUrl: 'http://mock.test'))..httpClientAdapter = s;

class _FakeSpin implements SpinRepository {
  _FakeSpin({this.left = 3, this.win = 20});

  int left;
  int win;
  AppFailure? spinFailure;
  var spins = 0;

  @override
  Future<SpinWheel> wheel() async => SpinWheel(segments: const [10, 20, 30, 40, 50, 90], spinsLeft: left);

  @override
  Future<SpinPrize> spin() async {
    spins++;
    if (spinFailure != null) throw spinFailure!;
    left--;
    return SpinPrize(id: 'SPN-$spins', discountPercent: win, expiresAt: null, spinsLeft: left);
  }
}

/// Frame by frame through the spin, the pause after it and the congratulations' entrance (the
/// pause is a timer, which pumpAndSettle alone does not run).
Future<void> _finishSpin(WidgetTester t) async {
  for (var i = 0; i < 60; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.pumpAndSettle();
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  group('SpinRemote', () {
    test('reads the wheel and the prize; the spin sends an Idempotency-Key', () async {
      final wheel = await SpinRemote(
        _dio(
          _Server(200, {
            'wheel': {
              'segments': [10, 20, 90],
              'spins_left': 2,
            },
          }),
        ),
      ).wheel();
      expect(wheel.segments, [10, 20, 90]);
      expect(wheel.spinsLeft, 2);

      final server = _Server(200, {
        'prize': {'id': 'SPN-1', 'discount_percent': 30, 'expires_at': '2026-11-02T10:00:00Z', 'spins_left': 1},
      });
      final prize = await SpinRemote(_dio(server), idempotencyKey: () => 'k-1').spin();
      expect(server.last!.method, 'POST');
      expect(server.last!.path, '/wallet/spin');
      expect(server.last!.headers['Idempotency-Key'], 'k-1');
      expect(prize.discountPercent, 30);
      expect(prize.expiresAt, DateTime.utc(2026, 11, 2, 10));
    });

    test('a wheel with one segment or a bad percentage, or a prize over 100%, is a ContractFailure', () async {
      for (final segments in [
        [10],
        [10, 0],
        [10, 'x'],
      ]) {
        await expectLater(
          SpinRemote(
            _dio(
              _Server(200, {
                'wheel': {'segments': segments, 'spins_left': 1},
              }),
            ),
          ).wheel(),
          throwsA(isA<ContractFailure>()),
        );
      }
      await expectLater(
        SpinRemote(
          _dio(
            _Server(200, {
              'prize': {'id': 'x', 'discount_percent': 120, 'spins_left': 0},
            }),
          ),
        ).spin(),
        throwsA(isA<ContractFailure>()),
      );
    });
  });

  test('banner kinds: OFFER, SPIN, and anything else is a normal banner', () {
    FeedBanner banner(Object? kind) => FeedBanner.fromJson(
      Json({'id': 'b', 'title': 't', 'body': 'b', 'cta': 'c', 'image_url': null, 'target': '30', 'kind': kind}),
    );
    expect(banner('OFFER').kind, BannerKind.offer);
    expect(banner('SPIN').kind, BannerKind.spin);
    expect(banner('NEW').kind, BannerKind.standard);
    expect(banner(null).kind, BannerKind.standard);
  });

  group('Spin & win', () {
    Future<void> open(WidgetTester t, _FakeSpin repo, {VoidCallback? onRecharge}) async {
      await loadAppFonts();
      await t.pumpWidget(
        ProviderScope(
          overrides: [spinRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: Builder(
              builder: (context) => Center(
                child: GestureDetector(
                  onTap: () => unawaited(showSpinWheel(context, onRecharge: onRecharge ?? () {})),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    testWidgets('Spin turns the wheel, then the congratulations show the prize; Recharge now runs', (t) async {
      final repo = _FakeSpin(win: 50);
      var recharged = 0;
      await open(t, repo, onRecharge: () => recharged++);
      expect(find.text(en.spinLeft(3)), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('10% OFF, 20% OFF, 30% OFF, 40% OFF, 50% OFF, 90% OFF')), findsOneWidget);

      await t.tap(find.text(en.spinButton));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text(en.spinSpinning), findsOneWidget);
      expect(repo.spins, 1);
      // A second tap while it turns does nothing.
      await t.tap(find.text(en.spinSpinning), warnIfMissed: false);
      await t.pump();
      expect(repo.spins, 1);

      await _finishSpin(t);
      expect(find.text(en.spinCongratsTitle), findsOneWidget);
      expect(find.text('50% OFF'), findsOneWidget);
      expect(find.text(en.spinButton), findsNothing, reason: 'the wheel closed');

      await t.tap(find.text(en.spinCongratsRecharge));
      await t.pumpAndSettle();
      expect(recharged, 1);
      expect(find.text(en.spinCongratsTitle), findsNothing);
    });

    testWidgets('a tap on the wheel spins too', (t) async {
      final repo = _FakeSpin();
      await open(t, repo);
      await t.tap(find.bySemanticsLabel(RegExp('Prize wheel')));
      await t.pump();
      expect(repo.spins, 1);
      await _finishSpin(t);
      expect(find.text('20% OFF'), findsOneWidget);
    });

    testWidgets('no spins left: Spin is off; SPIN_USED says so; a failed spin can be tried again', (t) async {
      final none = _FakeSpin(left: 0);
      await open(t, none);
      expect(find.text(en.spinNoneLeft), findsOneWidget);
      await t.tap(find.text(en.spinButton));
      await t.pump();
      expect(none.spins, 0);
      await t.tapAt(const Offset(5, 400));
      await t.pumpAndSettle();

      final used = _FakeSpin()..spinFailure = const ApiFailure(status: 409, code: 'SPIN_USED');
      await open(t, used);
      await t.tap(find.text(en.spinButton));
      await t.pumpAndSettle();
      expect(find.text(en.spinNoneLeft), findsOneWidget);
      await t.tapAt(const Offset(5, 400));
      await t.pumpAndSettle();

      final flaky = _FakeSpin()..spinFailure = const NetworkFailure();
      await open(t, flaky);
      await t.tap(find.text(en.spinButton));
      await t.pumpAndSettle();
      expect(find.text(en.spinFailed), findsOneWidget);
      flaky.spinFailure = null;
      await t.tap(find.text(en.spinButton));
      await t.pump();
      expect(flaky.spins, 2);
      await _finishSpin(t);
      expect(find.text(en.spinCongratsTitle), findsOneWidget);
    });

    testWidgets('the wheel stops with the won segment under the pointer', (t) async {
      // Each prize maps to its segment index: 10% is on top at rest, 90% is the last segment.
      for (final (win, index) in [(10, 0), (40, 3), (90, 5)]) {
        await open(t, _FakeSpin(win: win));
        await t.tap(find.text(en.spinButton));
        // To the end of the turn (4.2 s), before the pause closes the wheel.
        for (var i = 0; i < 45; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        final turns = t
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((c) => c.painter)
            .whereType<PrizeWheelPainter>()
            .single
            .turns;
        // The segment on top is the one whose center is nearest to -turns (mod 1).
        final top = ((-turns % 1) * 6).round() % 6;
        expect(top, index, reason: '$win% must stop under the pointer');
        await _finishSpin(t);
        await t.tap(find.text(en.spinCongratsLater));
        await t.pumpAndSettle();
      }
    });
  });
}
