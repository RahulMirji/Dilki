import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/core/storage/token_pair.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/auth/data/auth_models.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/auth/otp/otp_args.dart';
import 'package:dilki_mobile/features/auth/otp/otp_controller.dart';
import 'package:dilki_mobile/features/auth/phone/phone_controller.dart';
import 'package:dilki_mobile/features/auth/phone/sign_in_country.dart';
import 'package:dilki_mobile/features/startup/startup.dart';
import 'package:dilki_mobile/shared/widgets/inputs/phone_field.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

class _FakeApi extends Mock implements AuthRepository {}

// Fixtures: sample data for the tests only.
final _now = DateTime.utc(2026, 10, 21, 12);
const _session = SessionInfo(
  status: AccountStatus.active,
  role: UserRole.user,
  onboardingStep: OnboardingStep.done,
  legalAcceptanceRequired: false,
  strikePending: false,
);
const _config = RemoteConfig(
  minSupportedVersion: '1.0.0',
  maintenance: Maintenance(active: false),
  features: {},
  otpLength: 6,
);

ProviderContainer _container(_FakeApi api, {RemoteConfig config = _config, String version = '1.0.0'}) {
  final c = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(api),
      clockProvider.overrideWithValue(() => _now),
      appVersionProvider.overrideWithValue(version),
      remoteConfigProvider.overrideWith((ref) async => config),
      secureStoreProvider.overrideWithValue(SecureStore()),
    ],
    retry: (count, error) => null,
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('AppFailure', () {
    RequestOptions req() => RequestOptions(path: '/x');
    test('reads the error envelope', () {
      final f = AppFailure.from(
        DioException(
          requestOptions: req(),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: req(),
            statusCode: 429,
            data: {
              'error': {'code': 'AUTH_OTP_LOCKED', 'message': 'Locked', 'retry_after': 900, 'attempts_left': 0},
            },
          ),
        ),
      );
      expect(f, isA<ApiFailure>());
      final a = f as ApiFailure;
      expect(
        [a.status, a.code, a.retryAfter, a.attemptsLeft],
        [429, 'AUTH_OTP_LOCKED', const Duration(seconds: 900), 0],
      );
    });
    test('a response without the envelope keeps the status', () {
      final f =
          AppFailure.from(
                DioException(
                  requestOptions: req(),
                  type: DioExceptionType.badResponse,
                  response: Response(requestOptions: req(), statusCode: 502, data: 'Bad gateway'),
                ),
              )
              as ApiFailure;
      expect(f.code, 'HTTP_502');
      expect(f.retryAfter, isNull);
    });
    test('connection problems are network failures', () {
      expect(
        AppFailure.from(DioException(requestOptions: req(), type: DioExceptionType.connectionError)),
        isA<NetworkFailure>(),
      );
      final t =
          AppFailure.from(DioException(requestOptions: req(), type: DioExceptionType.receiveTimeout)) as NetworkFailure;
      expect(t.timedOut, isTrue);
    });
  });

  group('contract', () {
    test('a missing required field is a ContractFailure, never a default', () {
      expect(() => OtpSent.fromJson({'resend_after': 60}), throwsA(isA<ContractFailure>()));
      expect(() => SessionInfo.fromJson(Json({'status': 'ACTIVE', 'role': 'USER'})), throwsA(isA<ContractFailure>()));
      expect(
        () => SessionInfo.fromJson(
          Json({
            'status': 'SLEEPING',
            'role': 'USER',
            'onboarding_step': 'DONE',
            'legal_acceptance_required': false,
            'strike_pending': false,
          }),
        ),
        throwsA(isA<ContractFailure>()),
      );
      expect(
        SessionInfo.fromJson(
          Json({
            'status': 'ACTIVE',
            'role': 'USER',
            'onboarding_step': 'LIVE_PHOTO',
            'legal_acceptance_required': false,
            'strike_pending': false,
          }),
        ).onboardingStep,
        OnboardingStep.permissions,
      );
    });
  });

  group('startup', () {
    test('screenForSession: account gates first, then onboarding, then home by role', () {
      SessionInfo s({
        AccountStatus status = AccountStatus.active,
        UserRole role = UserRole.user,
        OnboardingStep step = OnboardingStep.done,
        bool legal = false,
        bool strike = false,
      }) => SessionInfo(
        status: status,
        role: role,
        onboardingStep: step,
        legalAcceptanceRequired: legal,
        strikePending: strike,
      );
      expect(screenForSession(s(status: AccountStatus.banned, legal: true)), '56');
      expect(screenForSession(s(status: AccountStatus.suspended)), '56');
      expect(screenForSession(s(status: AccountStatus.deleting)), '03A');
      expect(screenForSession(s(status: AccountStatus.underageBlocked)), '06.1');
      expect(screenForSession(s(legal: true, strike: true)), '68');
      expect(screenForSession(s(strike: true)), '57');
      expect(screenForSession(s(step: OnboardingStep.gender)), '04');
      expect(screenForSession(s(step: OnboardingStep.permissions)), '12');
      expect(screenForSession(s(role: UserRole.host)), '24');
      expect(screenForSession(s()), '13');
    });
    test('compareVersions', () {
      expect(compareVersions('1.0.10', '1.0.9'), 1);
      expect(compareVersions('1.0.0', '99.0.0'), -1);
      expect(compareVersions('1.0', '1.0.0'), 0);
    });
    test('no saved session shows the welcome; a saved one is routed', () async {
      final api = _FakeApi();
      expect(await _container(api).read(startupProvider.future), isA<ShowWelcome>());

      FlutterSecureStorage.setMockInitialValues({'dilki.access_token': 'a', 'dilki.refresh_token': 'r'});
      when(api.getSession).thenAnswer((_) async => _session);
      expect(await _container(api).read(startupProvider.future), const OpenScreen('13'));
    });
    test('review decisions while the app is closed open results; completed hosts open dashboard', () async {
      FlutterSecureStorage.setMockInitialValues({'dilki.access_token': 'a', 'dilki.refresh_token': 'r'});
      final api = _FakeApi();
      var serverStage = HostOnboardingStage.pending;
      when(api.getSession).thenAnswer(
        (_) async => SessionInfo(
          status: AccountStatus.active,
          role: serverStage == HostOnboardingStage.active ? UserRole.host : UserRole.user,
          onboardingStep: serverStage == HostOnboardingStage.active
              ? OnboardingStep.done
              : OnboardingStep.hostVerification,
          hostStage: serverStage,
          legalAcceptanceRequired: false,
          strikePending: false,
        ),
      );
      for (final next in {
        HostOnboardingStage.pending: '10',
        HostOnboardingStage.rejected: '11',
        HostOnboardingStage.approved: '11',
        HostOnboardingStage.active: '24',
      }.entries) {
        // Server state changes only after the previous app container has been destroyed.
        serverStage = next.key;
        final app = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(api),
            appVersionProvider.overrideWithValue('1.0.0'),
            remoteConfigProvider.overrideWith((ref) async => _config),
            secureStoreProvider.overrideWithValue(SecureStore()),
          ],
        );
        try {
          expect(await app.read(startupProvider.future), OpenScreen(next.value));
          final session = app.read(sessionProvider)!;
          expect(session.hostStage, next.key);
          if (next.key == HostOnboardingStage.approved || next.key == HostOnboardingStage.rejected) {
            expect(sessionRedirect(session, Uri.parse('/screen/10')), '/screen/11');
          }
        } finally {
          app.dispose();
        }
      }
      verify(api.getSession).called(4);
    });
    test('maintenance, minimum version, 401 and offline', () async {
      final api = _FakeApi();
      final down = RemoteConfig(
        minSupportedVersion: '1.0.0',
        maintenance: const Maintenance(active: true),
        features: const {},
        otpLength: 6,
      );
      expect(
        await _container(api, config: down).read(startupProvider.future),
        const OpenScreen('64', reason: 'Maintenance'),
      );
      expect(
        await _container(api, version: '0.9.0').read(startupProvider.future),
        const OpenScreen('64', reason: 'Force-Update'),
      );

      FlutterSecureStorage.setMockInitialValues({'dilki.access_token': 'a', 'dilki.refresh_token': 'r'});
      when(api.getSession).thenThrow(const ApiFailure(status: 401, code: 'AUTH_TOKEN_EXPIRED'));
      final c = _container(api);
      expect(await c.read(startupProvider.future), isA<ShowWelcome>());
      expect(await c.read(secureStoreProvider).readTokens(), isNull, reason: 'a rejected session is cleared');

      FlutterSecureStorage.setMockInitialValues({'dilki.access_token': 'a', 'dilki.refresh_token': 'r'});
      when(api.getSession).thenThrow(const NetworkFailure());
      expect(await _container(api).read(startupProvider.future), const OpenScreen('64', reason: 'No-Internet'));
    });
  });

  group('phone (02)', () {
    PhoneController ctrl(ProviderContainer c) {
      c.listen(phoneControllerProvider, (_, _) {});
      return c.read(phoneControllerProvider.notifier);
    }

    test('valid Indian mobile numbers give E.164 and the display form', () {
      final c = _container(_FakeApi());
      ctrl(c).edit('9876543210');
      final s = c.read(phoneControllerProvider);
      expect(s.isValid, isTrue);
      expect(s.e164, '+919876543210');
      expect(s.display, '+91 98765 43210');
      ctrl(c).edit('987654321');
      expect(c.read(phoneControllerProvider).isValid, isFalse);
    });

    test('the country is always India: a number from elsewhere is not valid', () {
      final c = _container(_FakeApi());
      // A valid US mobile number (+1 201 555 0123), read as Indian digits.
      ctrl(c).edit('2015550123');
      expect(c.read(phoneControllerProvider).isValid, isFalse);
      expect(c.read(phoneControllerProvider).e164, isNull);
      expect([SignInCountry.iso, SignInCountry.dialCode], ['IN', '91']);
    });

    test('an invalid number shows its error only after the field is left', () {
      final c = _container(_FakeApi());
      ctrl(c)
        ..edit('98765')
        ..blurred();
      expect(c.read(phoneControllerProvider).showInvalid, isTrue);
      ctrl(c).edit('987654');
      expect(c.read(phoneControllerProvider).showInvalid, isFalse);
    });

    test('send: success returns the OTP arguments with the server resend time', () async {
      final api = _FakeApi();
      when(
        () => api.sendOtp('+919876543210'),
      ).thenAnswer((_) async => const OtpSent(resendAfter: Duration(seconds: 60), expiresIn: Duration(seconds: 300)));
      final c = _container(api);
      ctrl(c).edit('9876543210');
      final args = await ctrl(c).send(online: true);
      expect(
        args,
        OtpArgs(e164: '+919876543210', display: '+91 98765 43210', resendAt: _now.add(const Duration(seconds: 60))),
      );
    });

    for (final digits in ['', '12345', '2015550123']) {
      test('send: rejected phone "$digits" shows validation without contacting auth', () async {
        final api = _FakeApi();
        final c = _container(api);
        ctrl(c).edit(digits);
        expect(await ctrl(c).send(online: true), isNull);
        expect(c.read(phoneControllerProvider).showInvalid, isTrue);
        expect(c.read(phoneControllerProvider).sending, isFalse);
        verifyNever(() => api.sendOtp(any()));
      });
    }

    test('send: repeated taps during a pending request send only one OTP', () async {
      final pending = Completer<OtpSent>();
      final api = _FakeApi();
      when(() => api.sendOtp(any())).thenAnswer((_) => pending.future);
      final c = _container(api);
      ctrl(c).edit('9876543210');
      final first = ctrl(c).send(online: true);
      expect(c.read(phoneControllerProvider).sending, isTrue);
      expect(await ctrl(c).send(online: true), isNull);
      pending.complete(const OtpSent(resendAfter: Duration(seconds: 60), expiresIn: Duration(seconds: 300)));
      expect(await first, isA<OtpArgs>());
      verify(() => api.sendOtp('+919876543210')).called(1);
    });

    test('send: rate limit, blocked number, invalid, network', () async {
      final api = _FakeApi();
      final c = _container(api);
      ctrl(c).edit('9876543210');

      when(
        () => api.sendOtp(any()),
      ).thenThrow(const ApiFailure(status: 429, code: 'AUTH_OTP_RATE_LIMITED', retryAfter: Duration(seconds: 299)));
      expect(await ctrl(c).send(online: true), isNull);
      final limited = c.read(phoneControllerProvider).error;
      expect(limited, isA<SendRateLimited>());
      expect((limited! as SendRateLimited).until, _now.add(const Duration(seconds: 299)));
      expect(ctrl(c).canSend(online: true), isFalse);
      ctrl(c).edit('9876543210');
      expect(
        c.read(phoneControllerProvider).error,
        isA<SendRateLimited>(),
        reason: 'editing does not lift a rate limit',
      );

      final c2 = _container(api);
      ctrl(c2).edit('9876543210');
      when(() => api.sendOtp(any())).thenThrow(const ApiFailure(status: 403, code: 'AUTH_PHONE_BLOCKED'));
      await ctrl(c2).send(online: true);
      expect(c2.read(phoneControllerProvider).error, isA<NumberBlocked>());
      expect(ctrl(c2).canSend(online: true), isFalse);
      ctrl(c2).edit('9876543211');
      expect(c2.read(phoneControllerProvider).error, isNull, reason: 'a new number clears "blocked"');

      when(() => api.sendOtp(any())).thenThrow(const ApiFailure(status: 400, code: 'AUTH_PHONE_INVALID'));
      await ctrl(c2).send(online: true);
      expect(c2.read(phoneControllerProvider).showInvalid, isTrue);

      ctrl(c2).edit('9876543210');
      when(() => api.sendOtp(any())).thenThrow(const NetworkFailure());
      await ctrl(c2).send(online: true);
      expect(c2.read(phoneControllerProvider).error, isA<SendFailed>());
      expect(ctrl(c2).canSend(online: false), isFalse, reason: 'offline blocks the request');
    });

    test('global RATE_LIMITED uses the server countdown on phone send', () async {
      final api = _FakeApi();
      when(
        () => api.sendOtp(any()),
      ).thenThrow(const ApiFailure(status: 429, code: 'RATE_LIMITED', retryAfter: Duration(seconds: 12)));
      final c = _container(api);
      ctrl(c).edit('9876543210');
      await ctrl(c).send(online: true);
      expect((c.read(phoneControllerProvider).error! as SendRateLimited).until, _now.add(const Duration(seconds: 12)));
    });

    test('a rate limit without retry_after is a failed send, not an invented wait', () async {
      final api = _FakeApi();
      when(() => api.sendOtp(any())).thenThrow(const ApiFailure(status: 429, code: 'AUTH_OTP_RATE_LIMITED'));
      final c = _container(api);
      ctrl(c).edit('9876543210');
      await ctrl(c).send(online: true);
      expect(c.read(phoneControllerProvider).error, isA<SendFailed>());
    });
  });

  group('OTP (03)', () {
    final args = OtpArgs(
      e164: '+919876543210',
      display: '+91 98765 43210',
      resendAt: _now.add(const Duration(seconds: 42)),
    );
    OtpController ctrl(ProviderContainer c) {
      c.listen(otpControllerProvider(args), (_, _) {});
      return c.read(otpControllerProvider(args).notifier);
    }

    OtpFormState state(ProviderContainer c) => c.read(otpControllerProvider(args));

    test('verify: success saves the tokens and returns the session', () async {
      final api = _FakeApi();
      when(() => api.verifyOtp('+919876543210', '482913')).thenAnswer(
        (_) async => const OtpVerified(
          tokens: TokenPair(accessToken: 'a1', refreshToken: 'r1'),
          isNewUser: true,
          session: _session,
        ),
      );
      final c = _container(api);
      expect(ctrl(c).canVerify(online: true, length: 6), isFalse);
      ctrl(c).edit('482913');
      expect(await ctrl(c).verify(online: true, length: 6), same(_session));
      final saved = await c.read(secureStoreProvider).readTokens();
      expect([saved!.accessToken, saved.refreshToken], ['a1', 'r1']);
    });

    test('verify: wrong code, then editing clears it', () async {
      final api = _FakeApi();
      when(
        () => api.verifyOtp(any(), any()),
      ).thenThrow(const ApiFailure(status: 400, code: 'AUTH_OTP_INVALID', attemptsLeft: 4));
      final c = _container(api);
      ctrl(c).edit('111111');
      await ctrl(c).verify(online: true, length: 6);
      expect(state(c).problem, isA<OtpWrong>());
      expect(ctrl(c).canVerify(online: true, length: 6), isFalse);
      ctrl(c).edit('11111');
      expect(state(c).problem, isNull);
    });

    test('verify: expired code makes Resend available at once', () async {
      final api = _FakeApi();
      when(() => api.verifyOtp(any(), any())).thenThrow(const ApiFailure(status: 410, code: 'AUTH_OTP_EXPIRED'));
      final c = _container(api);
      ctrl(c).edit('222222');
      await ctrl(c).verify(online: true, length: 6);
      expect(state(c).problem, isA<OtpExpired>());
      expect(state(c).resendAt, _now);
    });

    test('verify: lockout clears the digits for the server wait', () async {
      final api = _FakeApi();
      when(
        () => api.verifyOtp(any(), any()),
      ).thenThrow(const ApiFailure(status: 429, code: 'AUTH_OTP_LOCKED', retryAfter: Duration(seconds: 900)));
      final c = _container(api);
      ctrl(c).edit('333333');
      await ctrl(c).verify(online: true, length: 6);
      final p = state(c).problem;
      expect(p, isA<OtpLocked>());
      expect((p! as OtpLocked).until, _now.add(const Duration(seconds: 900)));
      expect(state(c).digits, isEmpty);
      expect(ctrl(c).locked, isTrue);
    });

    test('resend waits for the countdown, then sends and resets it', () async {
      final api = _FakeApi();
      when(
        () => api.sendOtp(any()),
      ).thenAnswer((_) async => const OtpSent(resendAfter: Duration(seconds: 60), expiresIn: Duration(seconds: 300)));
      final c = _container(api);
      await ctrl(c).resend();
      verifyNever(() => api.sendOtp(any()));

      final early = OtpArgs(e164: args.e164, display: args.display, resendAt: _now);
      c.listen(otpControllerProvider(early), (_, _) {});
      final n = c.read(otpControllerProvider(early).notifier)..edit('48');
      await n.resend();
      final s = c.read(otpControllerProvider(early));
      expect(s.sentAgain, 1);
      expect(s.digits, isEmpty);
      expect(s.resendAt, _now.add(const Duration(seconds: 60)));
    });

    test('global RATE_LIMITED uses the server countdown on verify and resend', () async {
      final api = _FakeApi();
      const failure = ApiFailure(status: 429, code: 'RATE_LIMITED', retryAfter: Duration(seconds: 18));
      when(() => api.verifyOtp(any(), any())).thenThrow(failure);
      when(() => api.sendOtp(any())).thenThrow(failure);
      final c = _container(api);
      ctrl(c).edit('123456');
      await ctrl(c).verify(online: true, length: 6);
      expect((state(c).problem! as OtpLocked).until, _now.add(const Duration(seconds: 18)));
      final early = OtpArgs(e164: args.e164, display: args.display, resendAt: _now);
      c.listen(otpControllerProvider(early), (_, _) {});
      await c.read(otpControllerProvider(early).notifier).resend();
      expect(
        (c.read(otpControllerProvider(early)).problem! as OtpResendLimited).until,
        _now.add(const Duration(seconds: 18)),
      );
    });

    test('formatCountdown', () {
      expect(formatCountdown(const Duration(seconds: 299)), '04:59');
      expect(formatCountdown(const Duration(milliseconds: 41200)), '00:42');
      expect(formatCountdown(const Duration(seconds: -3)), '00:00');
    });
  });

  group('NationalNumberFormatter', () {
    final f = NationalNumberFormatter(IsoCode.IN);
    TextEditingValue type(String text) => f.formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );
    test('formats as typed and caps the length', () {
      expect(type('98765').text, '98765');
      expect(type('987654').text, '98765 4');
      expect(type('9876543210').text, '98765 43210');
      expect(type('98765432109999').text, '98765 43210');
      expect(type('9876543210').selection.baseOffset, '98765 43210'.length);
    });
  });
}
