import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/l10n_delegates.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/core/session/session_info.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/onboarding/profile/basic_profile_controller.dart';
import 'package:frndu_mobile/features/onboarding/profile/basic_profile_screen.dart';
import 'package:frndu_mobile/features/onboarding/profile/data/profile_api.dart';
import 'package:frndu_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/data/uploads_api.dart';
import 'package:frndu_mobile/shared/widgets/media/crop_view.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';

class _FakeProfileApi extends Mock implements ProfileApi {}

class _FakeUploadsApi extends Mock implements UploadsApi {}

class _FakeUploader extends Mock implements Uploader {}

/// The session 05 left behind: onboarding at PROFILE with [role].
class _FixedSession extends SessionController {
  _FixedSession(this.role);

  final UserRole role;

  @override
  SessionInfo? build() => SessionInfo(
    status: AccountStatus.active,
    role: role,
    onboardingStep: OnboardingStep.profile,
    legalAcceptanceRequired: false,
    strikePending: false,
  );
}

// Fixtures: sample data for the tests only.
Map<String, Object?> _optionsJson() =>
    jsonDecode(File('test/fixtures/profile/options.json').readAsStringSync()) as Map<String, Object?>;
final _options = ProfileOptions.fromJson(_optionsJson());
final _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
const _next = SessionInfo(
  status: AccountStatus.active,
  role: UserRole.user,
  onboardingStep: OnboardingStep.livePhoto,
  legalAcceptanceRequired: false,
  strikePending: false,
);
const _ticket = UploadTicket(
  uploadId: 'upl_1',
  url: 'https://storage.example/upl_1?sig=x',
  method: 'PUT',
  headers: {'Content-Type': 'image/jpeg'},
  expiresIn: Duration(minutes: 10),
);

ProviderContainer _container({ProfileApi? api, Uploader? uploader}) {
  final c = ProviderContainer(
    overrides: [
      profileApiProvider.overrideWithValue(api ?? _FakeProfileApi()),
      uploaderProvider.overrideWithValue(uploader ?? _FakeUploader()),
    ],
    retry: (count, error) => null,
  );
  addTearDown(c.dispose);
  c.listen(basicProfileControllerProvider, (_, _) {});
  return c;
}

BasicProfileController _ctrl(ProviderContainer c) => c.read(basicProfileControllerProvider.notifier);

BasicProfileState _state(ProviderContainer c) => c.read(basicProfileControllerProvider);

/// A form that can be saved.
void _fill(ProviderContainer c) {
  _ctrl(c)
    ..editNickname('Aarav_22')
    ..setDateOfBirth(DateTime(1998, 3, 12))
    ..setStateCode('KA')
    ..toggleLanguage('hi', max: 5)
    ..toggleLanguage('en', max: 5);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    registerFallbackValue(
      ProfileSubmission(nickname: 'x', dateOfBirth: DateTime(2000), stateCode: 'x', languageCodes: const []),
    );
    registerFallbackValue(UploadPurpose.avatar);
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(_ticket);
  });

  group('contract', () {
    test('the options of the mock parse; referral and avatar are optional', () {
      expect(_options.nicknameMaxLength, 20);
      expect([_options.minAge, _options.maxAge, _options.languagesMin, _options.languagesMax], [18, 100, 1, 5]);
      expect(_options.languages.first, const ProfileChoice(code: 'hi', name: 'Hindi'));
      expect(_options.stateByCode('KA')?.name, 'Karnataka');
      expect(_options.referral!.accepts('FRN123'), isTrue);
      expect(_options.referral!.accepts('FRN12'), isFalse);
      expect(_options.avatar!.maxDimension, 1080);
      final bare = ProfileOptions.fromJson(
        _optionsJson()
          ..remove('referral')
          ..remove('avatar'),
      );
      expect(bare.referral, isNull);
      expect(bare.avatar, isNull);
    });
    test('a missing required block or a broken item is a ContractFailure, never a default', () {
      for (final key in ['nickname', 'date_of_birth', 'languages', 'states']) {
        expect(
          () => ProfileOptions.fromJson(_optionsJson()..remove(key)),
          throwsA(isA<ContractFailure>()),
          reason: key,
        );
      }
      final noName = _optionsJson();
      ((noName['states']! as List).first as Map).remove('name');
      expect(() => ProfileOptions.fromJson(noName), throwsA(isA<ContractFailure>()));
      final wrongRange = _optionsJson()..['languages'] = {'min': 3, 'max': 2, 'options': <Object?>[]};
      expect(() => ProfileOptions.fromJson(wrongRange), throwsA(isA<ContractFailure>()));
    });
    test('the save body: ISO date, optional fields left out', () {
      final base = ProfileSubmission(
        nickname: 'Aarav_22',
        dateOfBirth: DateTime(1998, 3, 2),
        stateCode: 'KA',
        languageCodes: const ['hi', 'en'],
      );
      expect(base.toJson(), {
        'nickname': 'Aarav_22',
        'date_of_birth': '1998-03-02',
        'state': 'KA',
        'languages': ['hi', 'en'],
      });
      final full = ProfileSubmission(
        nickname: 'A',
        dateOfBirth: DateTime(1998, 3, 2),
        stateCode: 'KA',
        languageCodes: const ['hi'],
        avatarUploadId: 'upl_1',
        referralCode: 'FRN123',
      );
      expect(full.toJson()['avatar_upload_id'], 'upl_1');
      expect(full.toJson()['referral_code'], 'FRN123');
    });
    test('upload ticket and status', () {
      final t = UploadTicket.fromJson({
        'upload_id': 'upl_1',
        'url': 'https://x',
        'method': 'PUT',
        'headers': {'Content-Type': 'image/jpeg'},
        'expires_in': 600,
      });
      expect(
        [t.uploadId, t.method, t.headers, t.expiresIn],
        [
          'upl_1',
          'PUT',
          {'Content-Type': 'image/jpeg'},
          const Duration(minutes: 10),
        ],
      );
      expect(
        () => UploadTicket.fromJson({
          'upload_id': 'u',
          'url': 'x',
          'method': 'PUT',
          'headers': {'a': 1},
          'expires_in': 1,
        }),
        throwsA(isA<ContractFailure>()),
      );
      final ready = UploadStatus.fromJson({'upload_id': 'upl_1', 'status': 'READY', 'url': 'https://cdn/x'});
      expect([ready.state, ready.url, ready.rejectReason], [UploadState.ready, 'https://cdn/x', null]);
      expect(
        UploadStatus.fromJson({'upload_id': 'u', 'status': 'REJECTED', 'reject_reason': 'MODERATION'}).rejectReason,
        'MODERATION',
      );
      expect(() => UploadStatus.fromJson({'upload_id': 'u', 'status': 'DONE'}), throwsA(isA<ContractFailure>()));
    });
  });

  test('ageOn counts whole years on today\'s date (the frames: 28, 16, 24)', () {
    final today = DateTime(2026, 10, 21);
    expect(ageOn(DateTime(1998, 3, 12), today), 28);
    expect(ageOn(DateTime(2010, 3, 12), today), 16);
    expect(ageOn(DateTime(2002, 8, 4), today), 24);
    expect(ageOn(DateTime(2008, 10, 21), today), 18, reason: 'birthday today');
    expect(ageOn(DateTime(2008, 10, 22), today), 17, reason: 'birthday tomorrow');
  });

  test('nicknameLength counts what a person sees as one character', () {
    expect(nicknameLength('Aarav_22'), 8);
    expect(nicknameLength('क्षत्रिय'), 'क्षत्रिय'.characters.length);
    expect(nicknameLength('क्षत्रिय'), lessThan('क्षत्रिय'.length));
  });

  group('form', () {
    test('languages: up to the server maximum, and a chosen one can be removed', () {
      final c = _container();
      for (final code in ['hi', 'en', 'kn', 'ta', 'mr', 'te']) {
        _ctrl(c).toggleLanguage(code, max: 5);
      }
      expect(_state(c).languages, ['hi', 'en', 'kn', 'ta', 'mr']);
      _ctrl(c).toggleLanguage('en', max: 5);
      expect(_state(c).languages, ['hi', 'kn', 'ta', 'mr']);
    });

    test('Complete Setup needs every required field, the options, a network and no upload in flight', () {
      final c = _container();
      expect(_ctrl(c).canSave(options: _options, online: true), isFalse);
      _fill(c);
      expect(_ctrl(c).canSave(options: _options, online: true), isTrue);
      expect(_ctrl(c).canSave(options: null, online: true), isFalse, reason: 'options not loaded');
      expect(_ctrl(c).canSave(options: _options, online: false), isFalse, reason: 'offline');
      _ctrl(c).toggleLanguage('hi', max: 5);
      _ctrl(c).toggleLanguage('en', max: 5);
      expect(_ctrl(c).canSave(options: _options, online: true), isFalse, reason: 'no language');
    });

    test('nickname check: the filter verdict shows, a failed request does not, editing clears it', () async {
      final api = _FakeProfileApi();
      final c = _container(api: api);
      _ctrl(c).editNickname('Aarav 98765');
      when(
        () => api.checkNickname('Aarav 98765'),
      ).thenThrow(const ApiFailure(status: 400, code: 'PROFILE_NICKNAME_REJECTED'));
      await _ctrl(c).checkNickname();
      expect(_state(c).nicknameProblem, NicknameProblem.rejected);
      _fill(c);
      expect(_state(c).nicknameProblem, isNull);

      when(() => api.checkNickname(any())).thenThrow(const ApiFailure(status: 400, code: 'PROFILE_NICKNAME_INVALID'));
      await _ctrl(c).checkNickname();
      expect(_state(c).nicknameProblem, NicknameProblem.invalid);
      expect(_ctrl(c).canSave(options: _options, online: true), isFalse);

      _ctrl(c).editNickname('Aarav');
      when(() => api.checkNickname(any())).thenThrow(const NetworkFailure());
      await _ctrl(c).checkNickname();
      expect(_state(c).nicknameProblem, isNull);
    });

    test('a nickname check that comes back after the nickname changed is dropped', () async {
      final api = _FakeProfileApi();
      final c = _container(api: api);
      _ctrl(c).editNickname('Aarav 98765');
      when(() => api.checkNickname(any())).thenAnswer((_) async {
        _ctrl(c).editNickname('Aarav');
        throw const ApiFailure(status: 400, code: 'PROFILE_NICKNAME_REJECTED');
      });
      await _ctrl(c).checkNickname();
      expect(_state(c).nicknameProblem, isNull);
    });

    test('referral: the length check on leaving the field, cleared by editing', () {
      final c = _container();
      _ctrl(c)
        ..toggleReferral()
        ..editReferral('FRN12')
        ..checkReferral(_options.referral!);
      expect(_state(c).referralInvalid, isTrue);
      _ctrl(c).editReferral('FRN123');
      expect(_state(c).referralInvalid, isFalse);
      _ctrl(c).checkReferral(_options.referral!);
      expect(_state(c).referralInvalid, isFalse);
    });
  });

  group('save', () {
    test('sends the form and returns the next session', () async {
      final api = _FakeProfileApi();
      when(() => api.save(any())).thenAnswer((_) async => _next);
      final c = _container(api: api);
      _fill(c);
      _ctrl(c)
        ..toggleReferral()
        ..editReferral('FRN123');
      expect(await _ctrl(c).save(options: _options, online: true), same(_next));
      final sent = verify(() => api.save(captureAny())).captured.single as ProfileSubmission;
      expect(sent.toJson(), {
        'nickname': 'Aarav_22',
        'date_of_birth': '1998-03-12',
        'state': 'KA',
        'languages': ['hi', 'en'],
        'referral_code': 'FRN123',
      });
      expect(_state(c).saving, isFalse);
    });

    test('a referral code is sent only while the row is open and the code is valid', () async {
      final api = _FakeProfileApi();
      when(() => api.save(any())).thenAnswer((_) async => _next);
      final c = _container(api: api);
      _fill(c);
      _ctrl(c)
        ..toggleReferral()
        ..editReferral('FRN12')
        ..checkReferral(_options.referral!);
      await _ctrl(c).save(options: _options, online: true);
      _ctrl(c)
        ..editReferral('FRN123')
        ..toggleReferral();
      await _ctrl(c).save(options: _options, online: true);
      final sent = verify(() => api.save(captureAny())).captured.cast<ProfileSubmission>();
      expect(sent.map((s) => s.referralCode), [null, null]);
    });

    test('field errors map to the drawn states; a refused referral does not block the next save', () async {
      final api = _FakeProfileApi();
      final c = _container(api: api);
      _fill(c);
      when(() => api.save(any())).thenThrow(const ApiFailure(status: 400, code: 'PROFILE_NICKNAME_REJECTED'));
      expect(await _ctrl(c).save(options: _options, online: true), isNull);
      expect(_state(c).nicknameProblem, NicknameProblem.rejected);
      expect(_state(c).failed, isFalse);

      _ctrl(c)
        ..editNickname('Aarav_23')
        ..toggleReferral()
        ..editReferral('FRN123');
      when(() => api.save(any())).thenThrow(const ApiFailure(status: 400, code: 'PROFILE_REFERRAL_INVALID'));
      await _ctrl(c).save(options: _options, online: true);
      expect(_state(c).referralInvalid, isTrue);
      expect(_ctrl(c).canSave(options: _options, online: true), isTrue, reason: 'non-blocking');

      when(() => api.save(any())).thenAnswer((_) async => _next);
      expect(await _ctrl(c).save(options: _options, online: true), same(_next));
      final last = verify(() => api.save(captureAny())).captured.last as ProfileSubmission;
      expect(last.referralCode, isNull, reason: 'the refused code is left out');
    });

    test('other failures show the Error banner until the next try; offline sends nothing', () async {
      final api = _FakeProfileApi();
      final c = _container(api: api);
      _fill(c);
      when(() => api.save(any())).thenThrow(const ApiFailure(status: 500, code: 'SERVER_ERROR'));
      await _ctrl(c).save(options: _options, online: true);
      expect(_state(c).failed, isTrue);
      when(() => api.save(any())).thenThrow(const NetworkFailure());
      await _ctrl(c).save(options: _options, online: true);
      expect(_state(c).failed, isTrue);
      clearInteractions(api);
      expect(await _ctrl(c).save(options: _options, online: false), isNull);
      verifyNever(() => api.save(any()));
    });
  });

  group('avatar', () {
    test('ready, rejected, and a failed upload keeps the photo it had', () async {
      final uploader = _FakeUploader();
      final c = _container(uploader: uploader);
      when(
        () => uploader.upload(
          purpose: UploadPurpose.avatar,
          bytes: any(named: 'bytes'),
          contentType: UploadMediaType.jpeg,
        ),
      ).thenAnswer((_) async => const UploadStatus(uploadId: 'upl_1', state: UploadState.ready));
      await _ctrl(c).uploadAvatar(_jpeg);
      final ready = _state(c).avatar;
      expect(ready, isA<AvatarReady>());
      expect((ready as AvatarReady).uploadId, 'upl_1');

      when(
        () => uploader.upload(
          purpose: any(named: 'purpose'),
          bytes: any(named: 'bytes'),
          contentType: any(named: 'contentType'),
        ),
      ).thenThrow(const NetworkFailure());
      await _ctrl(c).uploadAvatar(Uint8List.fromList([1, 2, 3]));
      expect(_state(c).avatar, same(ready));
      expect(_state(c).failed, isTrue);

      when(
        () => uploader.upload(
          purpose: any(named: 'purpose'),
          bytes: any(named: 'bytes'),
          contentType: any(named: 'contentType'),
        ),
      ).thenAnswer(
        (_) async => const UploadStatus(uploadId: 'upl_2', state: UploadState.rejected, rejectReason: 'MODERATION'),
      );
      await _ctrl(c).uploadAvatar(_jpeg);
      expect(_state(c).avatar, isA<AvatarRejected>());
      expect(_state(c).failed, isFalse);
    });

    test('Complete Setup waits for the upload; the saved profile carries the upload id', () async {
      final api = _FakeProfileApi();
      final uploader = _FakeUploader();
      final c = _container(api: api, uploader: uploader);
      _fill(c);
      final verdict = Completer<UploadStatus>();
      when(
        () => uploader.upload(
          purpose: any(named: 'purpose'),
          bytes: any(named: 'bytes'),
          contentType: any(named: 'contentType'),
        ),
      ).thenAnswer((_) => verdict.future);
      final upload = _ctrl(c).uploadAvatar(_jpeg);
      expect(_state(c).avatar, isA<AvatarUploading>());
      expect(_ctrl(c).canSave(options: _options, online: true), isFalse);
      verdict.complete(const UploadStatus(uploadId: 'upl_9', state: UploadState.ready));
      await upload;
      when(() => api.save(any())).thenAnswer((_) async => _next);
      await _ctrl(c).save(options: _options, online: true);
      final sent = verify(() => api.save(captureAny())).captured.single as ProfileSubmission;
      expect(sent.avatarUploadId, 'upl_9');
    });

    test('removing the photo during an upload drops the upload\'s result', () async {
      final uploader = _FakeUploader();
      final c = _container(uploader: uploader);
      when(
        () => uploader.upload(
          purpose: any(named: 'purpose'),
          bytes: any(named: 'bytes'),
          contentType: any(named: 'contentType'),
        ),
      ).thenAnswer((_) async => const UploadStatus(uploadId: 'upl_1', state: UploadState.ready));
      final upload = _ctrl(c).uploadAvatar(_jpeg);
      _ctrl(c).removeAvatar();
      await upload;
      expect(_state(c).avatar, isA<NoAvatar>());
    });
  });

  group('Uploader', () {
    test('sign, send, complete, then poll until the server has a verdict', () async {
      final api = _FakeUploadsApi();
      final waits = <Duration>[];
      when(
        () => api.sign(purpose: UploadPurpose.avatar, contentType: UploadMediaType.jpeg, size: 4),
      ).thenAnswer((_) async => _ticket);
      when(() => api.send(_ticket, _jpeg)).thenAnswer((_) async {});
      when(
        () => api.complete('upl_1'),
      ).thenAnswer((_) async => const UploadStatus(uploadId: 'upl_1', state: UploadState.processing));
      var polls = 0;
      when(() => api.status('upl_1')).thenAnswer(
        (_) async => UploadStatus(uploadId: 'upl_1', state: ++polls < 3 ? UploadState.processing : UploadState.ready),
      );
      final result = await Uploader(
        api,
        wait: (d) async => waits.add(d),
      ).upload(purpose: UploadPurpose.avatar, bytes: _jpeg, contentType: UploadMediaType.jpeg);
      expect(result.state, UploadState.ready);
      expect(polls, 3);
      expect(waits, Uploader.pollDelays.take(3));
      verifyInOrder([
        () => api.sign(purpose: UploadPurpose.avatar, contentType: UploadMediaType.jpeg, size: 4),
        () => api.send(_ticket, _jpeg),
        () => api.complete('upl_1'),
      ]);
    });

    test('a verdict at complete needs no polling; a scan that never ends is a failure', () async {
      final api = _FakeUploadsApi();
      when(
        () => api.sign(
          purpose: any(named: 'purpose'),
          contentType: any(named: 'contentType'),
          size: any(named: 'size'),
        ),
      ).thenAnswer((_) async => _ticket);
      when(() => api.send(any(), any())).thenAnswer((_) async {});
      when(
        () => api.complete(any()),
      ).thenAnswer((_) async => const UploadStatus(uploadId: 'upl_1', state: UploadState.rejected));
      final uploader = Uploader(api, wait: (_) async {});
      final rejected = await uploader.upload(
        purpose: UploadPurpose.livePhoto,
        bytes: _jpeg,
        contentType: UploadMediaType.jpeg,
      );
      expect(rejected.state, UploadState.rejected);
      verifyNever(() => api.status(any()));

      when(
        () => api.complete(any()),
      ).thenAnswer((_) async => const UploadStatus(uploadId: 'upl_1', state: UploadState.processing));
      when(
        () => api.status(any()),
      ).thenAnswer((_) async => const UploadStatus(uploadId: 'upl_1', state: UploadState.processing));
      await expectLater(
        uploader.upload(purpose: UploadPurpose.avatar, bytes: _jpeg, contentType: UploadMediaType.jpeg),
        throwsA(isA<UnexpectedFailure>()),
      );
      expect(UploadPurpose.livePhoto.wire, 'LIVE_PHOTO');
    });
  });

  group('crop output', () {
    test('encodeJpeg writes a baseline JPEG that decodes to the same picture', () {
      // 13 x 9: not a multiple of 8, so the edge blocks are padded.
      const w = 13, h = 9;
      final rgba = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          rgba[i] = x * 19;
          rgba[i + 1] = y * 28;
          rgba[i + 2] = 200;
          rgba[i + 3] = 255;
        }
      }
      final jpeg = encodeJpeg(rgba, w, h, quality: 90);
      expect(jpeg.sublist(0, 2), [0xFF, 0xD8]);
      expect(jpeg.sublist(jpeg.length - 2), [0xFF, 0xD9]);
      final decoded = img.decodeJpg(jpeg)!;
      expect([decoded.width, decoded.height], [w, h]);
      var error = 0;
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final p = decoded.getPixel(x, y);
          final i = (y * w + x) * 4;
          error +=
              (p.r - rgba[i]).abs().toInt() + (p.g - rgba[i + 1]).abs().toInt() + (p.b - rgba[i + 2]).abs().toInt();
        }
      }
      expect(error / (w * h * 3), lessThan(6), reason: 'mean channel error');
      expect(encodeJpeg(rgba, w, h, quality: 40).length, lessThan(jpeg.length));
    });

    testWidgets('cropSquareJpeg: a square of the window, at most the size limit, never upscaled', (tester) async {
      await tester.runAsync(() async {
        final image = await decodePhoto(File('test/fixtures/photos/rohan.jpg').readAsBytesSync());
        addTearDown(image.dispose);
        final small = await cropSquareJpeg(
          image,
          const Rect.fromLTWH(20, 30, 200, 200),
          maxDimension: 1080,
          maxBytes: 500000,
        );
        final a = img.decodeJpg(small)!;
        expect([a.width, a.height], [200, 200]);
        final capped = await cropSquareJpeg(
          image,
          const Rect.fromLTWH(0, 0, 300, 300),
          maxDimension: 120,
          maxBytes: 500000,
        );
        final b = img.decodeJpg(capped)!;
        expect([b.width, b.height], [120, 120]);
        await expectLater(
          cropSquareJpeg(image, const Rect.fromLTWH(0, 0, 300, 300), maxDimension: 300, maxBytes: 100),
          throwsA(isA<UnexpectedFailure>()),
        );
      });
    });

    testWidgets('the crop window opens covering the photo area and hands back the window in image pixels', (
      tester,
    ) async {
      final image = (await tester.runAsync<ui.Image>(
        () => decodePhoto(File('test/fixtures/photos/crop_placeholder.png').readAsBytesSync()),
      ))!;
      addTearDown(image.dispose);
      Rect? used;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(390, 844), padding: EdgeInsets.only(top: 47, bottom: 34)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: CropView(
              image: image,
              labels: const CropLabels(close: 'c', hint: 'h', usePhoto: 'Use', chooseAnother: 'a', area: 'p'),
              onClose: () {},
              onChooseAnother: () {},
              onUse: (r) => used = r,
            ),
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Use'));
      // The photo (1170 x 1386) covers the 390 x 462 area at 1/3; the window is 342 at (24, 160).
      expect(used, rectMoreOrLessEquals(const Rect.fromLTWH(72, 180, 1026, 1026)));
      // Dragging past the edge stops where the photo still covers the window.
      await tester.drag(find.bySemanticsLabel('p'), const Offset(300, 300));
      await tester.tap(find.bySemanticsLabel('Use'));
      expect(used, rectMoreOrLessEquals(const Rect.fromLTWH(0, 0, 1026, 1026)));
    });
  });

  group('screen', () {
    Future<void> pumpScreen(WidgetTester tester, ProfileApi api, {UserRole role = UserRole.user}) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileApiProvider.overrideWithValue(api),
            clockProvider.overrideWithValue(() => DateTime(2026, 10, 21)),
            onlineProvider.overrideWith((ref) => Stream.value(true)),
            sessionProvider.overrideWith(() => _FixedSession(role)),
          ],
          retry: (count, error) => null,
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: [Locale('en'), Locale('hi')],
            localizationsDelegates: appLocalizationsDelegates,
            home: BasicProfileScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    final en = lookupAppLocalizations(const Locale('en'));

    testWidgets('a host session shows the host copy; the limits and chips come from the options', (tester) async {
      final api = _FakeProfileApi();
      when(api.options).thenAnswer((_) async => _options);
      await pumpScreen(tester, api, role: UserRole.host);
      expect(find.text(en.profileSubtitleHost), findsOneWidget);
      expect(find.text(en.profileContinue), findsOneWidget);
      expect(find.text(en.profileNicknameCount(0, 20)), findsOneWidget);
      expect(find.text(en.profileDobHelper(18)), findsOneWidget);
      expect(find.text('Hindi'), findsOneWidget);
    });

    testWidgets('options that fail to load show the Error banner; the button loads them again', (tester) async {
      final api = _FakeProfileApi();
      when(api.options).thenThrow(const ContractFailure('"languages" is not an object'));
      await pumpScreen(tester, api);
      expect(find.text(en.genericError), findsOneWidget);
      expect(find.text(en.profileSubtitle), findsOneWidget);
      expect(find.text('Hindi'), findsNothing);
      when(api.options).thenAnswer((_) async => _options);
      await tester.tap(find.text(en.profileCompleteSetup));
      await tester.pump();
      await tester.pump();
      expect(find.text(en.genericError), findsNothing);
      expect(find.text('Hindi'), findsOneWidget);
      verify(api.options).called(2);
    });
  });
}
