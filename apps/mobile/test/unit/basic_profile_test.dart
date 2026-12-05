import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/onboarding/profile/avatar_choice_sheet.dart';
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_controller.dart';
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_screen.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/avatar_draft_repository.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_api.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:dilki_mobile/features/onboarding/profile/profile_form_controls.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/camera/camera_permission.dart';
import 'package:dilki_mobile/shared/camera/live_camera.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dilki_mobile/shared/widgets/media/crop_view.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';

import '../support/camera_fakes.dart';

class _FakeProfileApi extends Mock implements ProfileApi {}

class _FakeUploadsApi extends Mock implements UploadsApi {}

class _FakeUploader extends Mock implements Uploader {}

class _FakeDrafts extends Mock implements AvatarDraftRepository {}

/// The system picker (gallery or system camera), which 06 must never use: it records every ask.
class _SpyPicker implements PhotoPicker {
  final asked = <PhotoSource>[];

  @override
  Future<Uint8List?> pick(PhotoSource source, {required int maxDimension, bool rearCamera = false}) async {
    asked.add(source);
    return null;
  }
}

typedef _Encoder = Future<Uint8List> Function(Uint8List picked, AvatarRules rules);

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
  onboardingStep: OnboardingStep.permissions,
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

ProviderContainer _container({ProfileApi? api, Uploader? uploader, _Encoder? encoder, AvatarDraftRepository? drafts}) {
  final c = ProviderContainer(
    overrides: [
      profileApiProvider.overrideWithValue(api ?? _FakeProfileApi()),
      uploaderProvider.overrideWithValue(uploader ?? _FakeUploader()),
      if (encoder != null) avatarEncoderProvider.overrideWithValue(encoder),
      if (drafts != null) avatarDraftRepositoryProvider.overrideWithValue(drafts),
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
    test('setupLanguages falls back to server choices when launch codes are absent', () {
      final json = _optionsJson();
      json['languages'] = {
        'min': 2,
        'max': 5,
        'options': [
          {'code': 'en', 'name': 'English'},
          {'code': 'mr', 'name': 'Marathi'},
          {'code': 'hi', 'name': 'Hindi'},
        ],
      };
      final options = ProfileOptions.fromJson(json);
      expect(options.setupLanguages.map((c) => c.code), ['hi', 'en', 'mr']);
      expect(options.setupLanguagesMax, 3);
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
      expect(
        _ctrl(c).canSave(options: _options, online: true),
        isFalse,
        reason: 'the restored language picker requires a selection',
      );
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

  test('approved avatar drafts survive reopening and remain scoped to the signed-in account', () async {
    final api = _FakeProfileApi();
    when(api.accountId).thenAnswer((_) async => 'user-a');
    final drafts = _FakeDrafts();
    final saved = <String, SavedAvatarDraft>{};
    when(
      () => drafts.save(
        any(),
        uploadId: any(named: 'uploadId'),
        presetId: any(named: 'presetId'),
      ),
    ).thenAnswer((call) async {
      saved[call.positionalArguments.single as String] = SavedAvatarDraft(
        preview: _jpeg,
        uploadId: call.namedArguments[#uploadId] as String?,
        presetId: call.namedArguments[#presetId] as String?,
      );
    });
    when(() => drafts.restore(any())).thenAnswer((call) async => saved[call.positionalArguments.single]);
    when(() => drafts.clear(any())).thenAnswer((call) async {
      saved.remove(call.positionalArguments.single);
    });
    final uploader = _FakeUploader();
    when(
      () => uploader.upload(
        purpose: any(named: 'purpose'),
        bytes: any(named: 'bytes'),
        contentType: any(named: 'contentType'),
      ),
    ).thenAnswer((_) async => const UploadStatus(uploadId: 'approved-draft', state: UploadState.ready));
    final first = _container(api: api, uploader: uploader, drafts: drafts);
    await _ctrl(first).uploadAvatar(_jpeg);
    expect(saved['user-a']?.uploadId, 'approved-draft');
    final reopened = _container(api: api, drafts: drafts);
    await _ctrl(reopened).restoreAvatar();
    expect(_state(reopened).avatar, isA<AvatarReady>().having((avatar) => avatar.uploadId, 'upload', 'approved-draft'));
    final otherApi = _FakeProfileApi();
    when(otherApi.accountId).thenAnswer((_) async => 'user-b');
    final other = _container(api: otherApi, drafts: drafts);
    await _ctrl(other).restoreAvatar();
    expect(_state(other).avatar, isA<NoAvatar>());
    _ctrl(reopened).removeAvatar();
    await Future<void>.delayed(Duration.zero);
    expect(saved.containsKey('user-a'), isFalse);
  });

  test('browsing presets writes local drafts and never uploads or saves a profile', () async {
    final api = _FakeProfileApi();
    when(api.accountId).thenAnswer((_) async => 'preset-owner');
    when(() => api.save(any())).thenAnswer((_) async => _next);
    final drafts = _FakeDrafts();
    when(() => drafts.restore(any())).thenAnswer((_) async => null);
    when(
      () => drafts.save(
        any(),
        uploadId: any(named: 'uploadId'),
        presetId: any(named: 'presetId'),
      ),
    ).thenAnswer((_) async {});
    when(() => drafts.clear(any())).thenAnswer((_) async {});
    final uploader = _FakeUploader();
    final container = _container(api: api, uploader: uploader, drafts: drafts);
    await _ctrl(container).restoreAvatar();
    for (var index = 1; index <= 10; index++) {
      await _ctrl(container).selectPreset(_jpeg, 'v1-male-${index.toString().padLeft(2, '0')}');
    }
    verify(api.accountId).called(1);
    verifyNever(() => api.save(any()));
    verifyZeroInteractions(uploader);
    verify(() => drafts.save('preset-owner', presetId: 'v1-male-10')).called(1);
    _fill(container);
    await _ctrl(container).save(options: _options, online: true);
    final sent = verify(() => api.save(captureAny())).captured.single as ProfileSubmission;
    expect(sent.avatarPresetId, 'v1-male-10');
    expect(sent.avatarUploadId, isNull);
    verifyZeroInteractions(uploader);
  });

  test('upload failure keeps a retryable photo and blocks completion until approval', () async {
    final uploader = _FakeUploader();
    when(
      () => uploader.upload(
        purpose: any(named: 'purpose'),
        bytes: any(named: 'bytes'),
        contentType: any(named: 'contentType'),
      ),
    ).thenThrow(const NetworkFailure());
    final c = _container(uploader: uploader);
    _fill(c);
    await _ctrl(c).uploadAvatar(_jpeg);
    expect(_state(c).avatar, isA<AvatarTaken>());
    expect(_ctrl(c).canSave(options: _options, online: true), isFalse);
    when(
      () => uploader.upload(
        purpose: any(named: 'purpose'),
        bytes: any(named: 'bytes'),
        contentType: any(named: 'contentType'),
      ),
    ).thenAnswer((_) async => const UploadStatus(uploadId: 'retry-approved', state: UploadState.ready));
    await _ctrl(c).uploadAvatar((_state(c).avatar as AvatarTaken).preview);
    expect(_state(c).avatar, isA<AvatarReady>());
    expect(_ctrl(c).canSave(options: _options, online: true), isTrue);
  });

  test('slow draft restoration cannot replace a newer explicit avatar choice', () async {
    final api = _FakeProfileApi();
    when(api.accountId).thenAnswer((_) async => 'user-a');
    final drafts = _FakeDrafts();
    final slow = Completer<SavedAvatarDraft?>();
    when(() => drafts.restore(any())).thenAnswer((_) => slow.future);
    when(
      () => drafts.save(
        any(),
        uploadId: any(named: 'uploadId'),
        presetId: any(named: 'presetId'),
      ),
    ).thenAnswer((_) async {});
    final c = _container(api: api, drafts: drafts);
    final loading = _ctrl(c).restoreAvatar();
    await Future<void>.delayed(Duration.zero);
    await _ctrl(c).selectPreset(_jpeg, 'v1-female-01');
    slow.complete(SavedAvatarDraft(preview: _jpeg, uploadId: 'old-draft'));
    await loading;
    expect(_state(c).avatar, isA<AvatarPreset>().having((avatar) => avatar.presetId, 'preset', 'v1-female-01'));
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

  group('avatar taken on this phone', () {
    final rules = _options.avatar!;

    test('the shot shows at once under the ring, becomes its square and is kept; nothing is uploaded', () async {
      final uploader = _FakeUploader();
      final cut = Completer<Uint8List>();
      final asked = <AvatarRules>[];
      final c = _container(
        uploader: uploader,
        encoder: (picked, r) {
          asked.add(r);
          return cut.future;
        },
      );
      _fill(c);
      final shot = Uint8List.fromList([1, 2, 3, 4, 5]);
      final taking = _ctrl(c).takeAvatar(shot, rules);
      expect(_state(c).avatar, isA<AvatarUploading>().having((a) => a.preview, 'preview', isNull));
      expect(_ctrl(c).canSave(options: _options, online: true), isFalse, reason: 'not while it is being cut');
      cut.complete(_jpeg);
      await taking;
      expect(_state(c).avatar, isA<AvatarTaken>().having((a) => a.preview, 'preview', _jpeg));
      expect(_state(c).failed, isFalse);
      expect(_ctrl(c).canSave(options: _options, online: true), isFalse);
      expect(asked.single, same(rules), reason: 'cut to the limits the server gave');
      verifyZeroInteractions(uploader);
    });

    test('Complete Setup waits for a prepared photo to be uploaded', () async {
      final api = _FakeProfileApi();
      final c = _container(api: api, encoder: (_, _) async => _jpeg);
      _fill(c);
      await _ctrl(c).takeAvatar(Uint8List.fromList([9]), rules);
      expect(await _ctrl(c).save(options: _options, online: true), isNull);
      verifyNever(() => api.save(any()));
    });

    test('a shot that cannot be read leaves 06 as it was, without the Error banner', () async {
      var readable = true;
      final c = _container(
        encoder: (picked, _) async => readable ? picked : throw const FormatException('not a picture'),
      );
      readable = false;
      await _ctrl(c).takeAvatar(Uint8List.fromList([1]), rules);
      expect(_state(c).avatar, isA<NoAvatar>());
      expect(_state(c).failed, isFalse);
      readable = true;
      await _ctrl(c).takeAvatar(Uint8List.fromList([2, 2]), rules);
      final kept = _state(c).avatar;
      expect(kept, isA<AvatarTaken>());
      readable = false;
      await _ctrl(c).takeAvatar(Uint8List.fromList([3, 3, 3]), rules);
      expect(_state(c).avatar, same(kept), reason: 'the photo it had stays');
      expect(_state(c).failed, isFalse);
    });

    test('a newer shot wins over an older one still being cut', () async {
      final slow = Completer<Uint8List>();
      var calls = 0;
      final c = _container(encoder: (picked, _) => calls++ == 0 ? slow.future : Future.value(Uint8List.fromList([2])));
      final older = _ctrl(c).takeAvatar(Uint8List.fromList([1]), rules);
      await _ctrl(c).takeAvatar(Uint8List.fromList([9]), rules);
      expect(_state(c).avatar, isA<AvatarTaken>().having((a) => a.preview, 'preview', [2]));
      slow.complete(Uint8List.fromList([1, 1]));
      await older;
      expect(_state(c).avatar, isA<AvatarTaken>().having((a) => a.preview, 'preview', [2]));
    });

    test('removing the photo while it is being cut drops the result', () async {
      final cut = Completer<Uint8List>();
      final c = _container(encoder: (picked, _) => cut.future);
      final taking = _ctrl(c).takeAvatar(Uint8List.fromList([1]), rules);
      _ctrl(c).removeAvatar();
      cut.complete(_jpeg);
      await taking;
      expect(_state(c).avatar, isA<NoAvatar>());
    });
  });

  group('Uploader', () {
    test('sign, send, complete, then poll until the server has a verdict', () async {
      final api = _FakeUploadsApi();
      final waits = <Duration>[];
      when(
        () => api.sign(
          purpose: UploadPurpose.avatar,
          contentType: UploadMediaType.jpeg,
          size: 4,
          checksum: any(named: 'checksum'),
        ),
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
        () => api.sign(
          purpose: UploadPurpose.avatar,
          contentType: UploadMediaType.jpeg,
          size: 4,
          checksum: any(named: 'checksum'),
        ),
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
          checksum: any(named: 'checksum'),
        ),
      ).thenAnswer((_) async => _ticket);
      when(() => api.send(any(), any())).thenAnswer((_) async {});
      when(
        () => api.complete(any()),
      ).thenAnswer((_) async => const UploadStatus(uploadId: 'upl_1', state: UploadState.rejected));
      final uploader = Uploader(api, wait: (_) async {});
      final rejected = await uploader.upload(
        purpose: UploadPurpose.reportEvidence,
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
      expect(UploadPurpose.reportEvidence.wire, 'REPORT_EVIDENCE');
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

    testWidgets('centerSquareJpeg: the centered square of a wide or a tall photo, never upscaled', (tester) async {
      await tester.runAsync(() async {
        // Red, then a green band that holds the whole centered square, then blue.
        Uint8List banded({required int width, required int height}) {
          final photo = img.Image(width: width, height: height);
          final long = width > height;
          for (var y = 0; y < height; y++) {
            for (var x = 0; x < width; x++) {
              final at = long ? x : y;
              if (at < 15) {
                photo.setPixelRgb(x, y, 255, 0, 0);
              } else if (at < 45) {
                photo.setPixelRgb(x, y, 0, 255, 0);
              } else {
                photo.setPixelRgb(x, y, 0, 0, 255);
              }
            }
          }
          return Uint8List.fromList(img.encodePng(photo));
        }

        for (final (width, height) in [(60, 24), (24, 60)]) {
          final jpeg = await centerSquareJpeg(
            banded(width: width, height: height),
            maxDimension: 1080,
            maxBytes: 500000,
          );
          final out = img.decodeJpg(jpeg)!;
          expect([out.width, out.height], [24, 24], reason: '${width}x$height');
          for (final (x, y) in [(1, 1), (22, 1), (12, 12), (1, 22), (22, 22)]) {
            final p = out.getPixel(x, y);
            expect([p.r < 60, p.g > 190, p.b < 60], [true, true, true], reason: '${width}x$height at $x,$y');
          }
        }
        final capped = await centerSquareJpeg(banded(width: 60, height: 24), maxDimension: 10, maxBytes: 500000);
        expect(img.decodeJpg(capped)!.width, 10);
        await expectLater(
          centerSquareJpeg(Uint8List.fromList([1, 2, 3]), maxDimension: 10, maxBytes: 500000),
          throwsA(anything),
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
    Future<void> pumpScreen(
      WidgetTester tester,
      ProfileApi api, {
      UserRole role = UserRole.user,
      List<Override> overrides = const [],
    }) async {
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
            ...overrides,
          ],
          retry: (count, error) => null,
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: BasicProfileScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    final en = lookupAppLocalizations(const Locale('en'));

    testWidgets('only the four requested language pills toggle and submit their selection', (tester) async {
      final api = _FakeProfileApi();
      when(() => api.save(any())).thenAnswer((_) async => _next);
      when(api.options).thenAnswer((_) async => _options);
      await pumpScreen(tester, api);
      final container = ProviderScope.containerOf(tester.element(find.byType(BasicProfileScreen)));
      final controller = container.read(basicProfileControllerProvider.notifier);
      controller
        ..editNickname('Aarav_22')
        ..setDateOfBirth(DateTime(1998, 3, 12))
        ..setStateCode('KA');
      await tester.pump();
      expect(find.text(en.profileLanguagesLabel), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(find.text('English'), findsNothing);
      expect(find.text('Marathi'), findsNothing);
      for (final name in ['Kannada', 'Hindi', 'Telugu', 'Tamil']) {
        expect(find.text(name), findsOneWidget);
      }
      expect(controller.canSave(options: _options, online: true), isFalse);
      await tester.ensureVisible(find.text('Kannada'));
      await tester.tap(find.text('Kannada'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hindi'));
      await tester.pumpAndSettle();
      expect(container.read(basicProfileControllerProvider).languages, ['kn', 'hi']);
      expect(find.text(en.profileLanguagesCount(2, 4)), findsOneWidget);
      expect(controller.canSave(options: _options, online: true), isTrue);
      await tester.tap(find.text('Hindi'));
      await tester.pumpAndSettle();
      expect(container.read(basicProfileControllerProvider).languages, ['kn']);
      await controller.save(options: _options, online: true);
      final sent = verify(() => api.save(captureAny())).captured.single as ProfileSubmission;
      expect(sent.languageCodes, ['kn']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a host session shows the host copy; the limits and chips come from the options', (tester) async {
      final api = _FakeProfileApi();
      when(api.options).thenAnswer((_) async => _options);
      await pumpScreen(tester, api, role: UserRole.host);
      expect(find.text(en.profileSubtitleHost), findsOneWidget);
      expect(find.text(en.profileContinue), findsOneWidget);
      expect(find.text(en.profileNicknameCount(0, 20)), findsNothing);
      await tester.tap(find.byType(TextField).first);
      await tester.pump();
      expect(find.text(en.profileNicknameCount(0, 20)), findsOneWidget);
      expect(find.text(en.profileDobHelper(18)), findsNothing);
      expect(find.text(en.profileReferralToggle), findsOneWidget);
    });

    testWidgets('options load without unsupported avatar or referral rules and clear the error banner', (tester) async {
      final api = _FakeProfileApi();
      final options = ProfileOptions.fromJson(
        _optionsJson()
          ..remove('avatar')
          ..remove('referral'),
      );
      when(api.options).thenAnswer((_) async => options);
      await pumpScreen(tester, api);
      expect(find.text(en.genericError), findsNothing);
      expect(find.text(en.profileNicknameCount(0, 20)), findsNothing);
      await tester.tap(find.byType(TextField).first);
      await tester.pump();
      expect(find.text(en.profileNicknameCount(0, 20)), findsOneWidget);
      expect(find.text(en.profileDobHelper(18)), findsNothing);
      expect(find.text(en.profileReferralToggle), findsNothing);
      verifyNever(() => api.save(any()));
      expect(tester.takeException(), isNull);
    });

    /// 06 with the avatar camera's fakes; the encoder hands the shot back as it is.
    Future<({FakeLiveCamera camera, FakeCameraPermission permission, _SpyPicker picker, _FakeUploader uploader})>
    pumpWithCamera(WidgetTester tester, {CameraAccess access = CameraAccess.granted}) async {
      final api = _FakeProfileApi();
      when(api.options).thenAnswer((_) async => _options);
      final camera = FakeLiveCamera()..shot = img.encodeJpg(img.Image(width: 8, height: 8));
      final permission = FakeCameraPermission(access);
      final picker = _SpyPicker();
      final uploader = _FakeUploader();
      when(
        () => uploader.upload(
          purpose: any(named: 'purpose'),
          bytes: any(named: 'bytes'),
          contentType: any(named: 'contentType'),
        ),
      ).thenAnswer((_) async => const UploadStatus(uploadId: 'uploaded-camera', state: UploadState.ready));
      await pumpScreen(
        tester,
        api,
        overrides: [
          liveCameraProvider.overrideWithValue(camera),
          cameraPermissionProvider.overrideWithValue(permission),
          photoPickerProvider.overrideWithValue(picker),
          uploaderProvider.overrideWithValue(uploader),
          avatarEncoderProvider.overrideWithValue((picked, _) async => picked),
        ],
      );
      return (camera: camera, permission: permission, picker: picker, uploader: uploader);
    }

    for (final gender in ['MALE', 'FEMALE']) {
      testWidgets('$gender carousel shows five choices and slides the next avatar into place', (tester) async {
        final body = _optionsJson();
        (body['avatar'] as Map<String, Object?>)['gender'] = gender;
        final options = ProfileOptions.fromJson(body);
        final api = _FakeProfileApi();
        when(api.options).thenAnswer((_) async => options);
        final uploader = _FakeUploader();
        await pumpScreen(tester, api, overrides: [uploaderProvider.overrideWithValue(uploader)]);
        await tester.pumpAndSettle();
        final holder = find.byKey(const ValueKey('profile-avatar-holder'));
        final initialPosition = tester.getRect(holder);
        expect(initialPosition.width, greaterThan(104 * 1.05));
        expect(initialPosition.center.dx, closeTo(390 / 2, 0.01));
        final label = gender == 'MALE' ? en.genderMale : en.genderFemale;
        final oppositeLabel = gender == 'MALE' ? en.genderFemale : en.genderMale;
        Finder choices(String label) => find.bySemanticsLabel(
          RegExp(
            '^$label'
            r' [0-9]+$',
          ),
        );
        expect(choices(label), findsNWidgets(5));
        expect(choices(oppositeLabel), findsNothing);
        final right = find.bySemanticsLabel('$label 2');
        final rightBefore = tester.getCenter(right);
        expect(rightBefore.dx, greaterThan(initialPosition.center.dx));
        final neighbor = tester.renderObject<RenderBox>(find.byKey(const ValueKey('profile-avatar-neighbor-10001')));
        final paintedWidth =
            (neighbor.localToGlobal(Offset(neighbor.size.width, 0)) - neighbor.localToGlobal(Offset.zero)).dx;
        expect(paintedWidth, lessThan(initialPosition.width));
        final opacity = tester.widget<Opacity>(
          find
              .ancestor(of: find.byKey(const ValueKey('profile-avatar-neighbor-10001')), matching: find.byType(Opacity))
              .first,
        );
        expect(opacity.opacity, 0.66);
        final carousel = find.byKey(const ValueKey('profile-avatar-presets'));
        final gesture = await tester.startGesture(tester.getCenter(carousel));
        await gesture.moveBy(const Offset(-45, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(-45, 0));
        await tester.pump();
        expect(tester.getCenter(right).dx, lessThan(rightBefore.dx));
        await gesture.moveBy(const Offset(-55, 0));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(tester.getRect(holder), initialPosition);
        expect(tester.getCenter(find.bySemanticsLabel('$label 2')).dx, closeTo(390 / 2, 0.01));
        expect(tester.getCenter(find.bySemanticsLabel('$label 1')).dx, lessThan(390 / 2));
        expect(choices(label), findsNWidgets(5));
        final container = ProviderScope.containerOf(tester.element(find.byType(BasicProfileScreen)));
        expect(
          container.read(basicProfileControllerProvider).avatar,
          isA<AvatarPreset>().having((avatar) => avatar.presetId, 'selected preset', 'v1-${gender.toLowerCase()}-02'),
        );
        expect(find.byType(AvatarChoiceSheet), findsNothing);
        verifyZeroInteractions(uploader);
        // Wrap back to the last matching avatar with two reverse swipes.
        await tester.drag(carousel, const Offset(100, 0));
        await tester.pumpAndSettle();
        await tester.drag(carousel, const Offset(100, 0));
        await tester.pumpAndSettle();
        expect(
          container.read(basicProfileControllerProvider).avatar,
          isA<AvatarPreset>().having((avatar) => avatar.presetId, 'wrapped preset', 'v1-${gender.toLowerCase()}-10'),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the pencil sheet offers personal photos while presets stay in the form', (tester) async {
      final (:camera, :permission, :picker, :uploader) = await pumpWithCamera(tester);
      expect(find.bySemanticsLabel(en.profileAddPhoto), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(en.profileAddPhoto));
      await tester.pumpAndSettle();

      // Avatar choice sheet shows options
      expect(find.text(en.profilePhotoSheetTitle), findsOneWidget);
      expect(find.text(en.profileTakePhoto), findsOneWidget);
      expect(find.text(en.profileChoosePhoto), findsOneWidget);
      expect(
        find.descendant(of: find.byType(AvatarChoiceSheet), matching: find.text(en.profileChooseAvatar)),
        findsNothing,
      );

      // Choosing camera opens camera viewfinder
      await tester.tap(find.text(en.profileTakePhoto));
      await tester.pumpAndSettle();
      expect(find.text(en.cameraLookTitle), findsOneWidget);
      expect(camera.opens, 1);
      expect(find.bySemanticsLabel(en.cameraShutter), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(en.cameraShutter));
      await tester.pumpAndSettle();
      // Back on 06 at once, with the photo and nothing left to press.
      expect(find.text(en.cameraLookTitle), findsNothing);
      expect(find.bySemanticsLabel(en.profileAddPhoto), findsNothing);
      expect(find.bySemanticsLabel(en.profileChangePhoto), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is Image && w.image is MemoryImage && listEquals((w.image as MemoryImage).bytes, camera.shot),
        ),
        findsOneWidget,
      );
      expect(camera.captures, 1);
      verify(
        () => uploader.upload(
          purpose: UploadPurpose.avatar,
          bytes: any(named: 'bytes'),
          contentType: UploadMediaType.jpeg,
        ),
      ).called(1);
    });

    testWidgets('going back from the camera changes nothing', (tester) async {
      final (:camera, :permission, :picker, :uploader) = await pumpWithCamera(tester);
      await tester.tap(find.bySemanticsLabel(en.profileAddPhoto));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.profileTakePhoto));
      await tester.pumpAndSettle();
      expect(find.text(en.cameraLookTitle), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(en.back).last);
      await tester.pumpAndSettle();
      expect(find.text(en.cameraLookTitle), findsNothing);
      expect(find.bySemanticsLabel(en.profileAddPhoto), findsOneWidget);
      expect(find.bySemanticsLabel(en.profileChangePhoto), findsNothing);
      expect(camera.captures, 0);
      expect(picker.asked, isEmpty);
    });

    testWidgets('a refused camera permission closes the camera and leaves 06 as it was', (tester) async {
      final (:camera, :permission, :picker, :uploader) = await pumpWithCamera(tester, access: CameraAccess.denied);
      await tester.tap(find.bySemanticsLabel(en.profileAddPhoto));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.profileTakePhoto));
      await tester.pumpAndSettle();
      expect(permission.requests, 1);
      expect(camera.opens, 0);
      expect(find.text(en.cameraLookTitle), findsNothing);
      expect(find.bySemanticsLabel(en.profileAddPhoto), findsOneWidget);
      expect(picker.asked, isEmpty, reason: 'no fallback to the system camera or the gallery');
    });

    testWidgets('a camera that is off for good shows the dialog; Not now returns to 06', (tester) async {
      final (:camera, :permission, :picker, :uploader) = await pumpWithCamera(tester, access: CameraAccess.blocked);
      await tester.tap(find.bySemanticsLabel(en.profileAddPhoto));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.profileTakePhoto));
      await tester.pumpAndSettle();
      expect(find.text(en.cameraOffTitle), findsOneWidget);
      await tester.tap(find.text(en.cameraOpenSettings));
      await tester.pumpAndSettle();
      expect(permission.settingsOpened, 1);
      expect(find.text(en.cameraOffTitle), findsOneWidget, reason: 'it stays while the settings are open');
      await tester.tap(find.text(en.cameraNotNow));
      await tester.pumpAndSettle();
      expect(find.text(en.cameraOffTitle), findsNothing);
      expect(find.text(en.cameraLookTitle), findsNothing);
      expect(find.bySemanticsLabel(en.profileAddPhoto), findsOneWidget);
      expect(camera.opens, 0);
      expect(picker.asked, isEmpty);
    });

    testWidgets('options that fail to load show the Error banner; the button loads them again', (tester) async {
      final api = _FakeProfileApi();
      when(api.options).thenThrow(const ContractFailure('"languages" is not an object'));
      await pumpScreen(tester, api);
      expect(find.text(en.failureUnexpectedBody), findsOneWidget);
      expect(find.text(en.profileSubtitle), findsOneWidget);
      expect(find.text(en.profileReferralToggle), findsNothing);
      final retry = Completer<ProfileOptions>();
      when(api.options).thenAnswer((_) => retry.future);
      await tester.ensureVisible(find.text(en.systemRetry));
      await tester.tap(find.text(en.systemRetry));
      await tester.pump();
      await tester.pump();
      expect(find.text(en.failureUnexpectedBody), findsOneWidget);
      expect(tester.widget<ProfileSubmitButton>(find.byType(ProfileSubmitButton)).loading, isTrue);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
      retry.complete(_options);
      await tester.pump();
      await tester.pump();
      expect(find.text(en.failureUnexpectedBody), findsNothing);
      expect(find.text(en.profileReferralToggle), findsOneWidget);
      verify(api.options).called(2);
    });

    testWidgets('nickname stays disabled until its real server limit has loaded', (tester) async {
      final api = _FakeProfileApi();
      final options = Completer<ProfileOptions>();
      when(api.options).thenAnswer((_) => options.future);
      await pumpScreen(tester, api);
      expect(tester.widget<TextField>(find.byType(TextField).first).enabled, isFalse);
      options.complete(_options);
      await tester.pump();
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField).first).enabled, isTrue);
      await tester.enterText(find.byType(TextField).first, 'a' * 24);
      expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text.length, 20);
    });

    testWidgets('an options retry that fails remains retryable and keeps the error visible', (tester) async {
      final api = _FakeProfileApi();
      when(api.options).thenThrow(const NetworkFailure());
      await pumpScreen(tester, api);
      final retry = Completer<ProfileOptions>();
      when(api.options).thenAnswer((_) => retry.future);
      await tester.ensureVisible(find.text(en.systemRetry));
      await tester.tap(find.text(en.systemRetry));
      await tester.pump();
      expect(tester.widget<ProfileSubmitButton>(find.byType(ProfileSubmitButton)).loading, isTrue);
      retry.completeError(const NetworkFailure());
      await tester.pump();
      await tester.pump();
      expect(find.text(en.failureConnectionBody), findsOneWidget);
      expect(find.text(en.systemRetry), findsOneWidget);
      expect(tester.widget<ProfileSubmitButton>(find.byType(ProfileSubmitButton)).loading, isFalse);
      expect(tester.widget<TextField>(find.byType(TextField).first).enabled, isFalse);
    });

    for (final gender in ['MALE', 'FEMALE']) {
      testWidgets('opening $gender profile setup pre-selects the first avatar and submits it by default', (
        tester,
      ) async {
        final body = _optionsJson();
        (body['avatar'] as Map<String, Object?>)['gender'] = gender;
        final options = ProfileOptions.fromJson(body);
        final api = _FakeProfileApi();
        when(api.options).thenAnswer((_) async => options);
        when(() => api.save(any())).thenAnswer((_) async => _next);
        await pumpScreen(tester, api);
        await tester.pumpAndSettle();

        final container = ProviderScope.containerOf(tester.element(find.byType(BasicProfileScreen)));
        final expectedId = 'v1-${gender.toLowerCase()}-01';
        expect(
          container.read(basicProfileControllerProvider).avatar,
          isA<AvatarPreset>().having((a) => a.presetId, 'default preset', expectedId),
        );
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName == 'assets/avatars/$expectedId.webp',
          ),
          findsOneWidget,
        );

        final ctrl = container.read(basicProfileControllerProvider.notifier);
        ctrl
          ..editNickname('Aarav_22')
          ..setDateOfBirth(DateTime(1998, 3, 12))
          ..setStateCode('KA')
          ..toggleLanguage('hi', max: options.setupLanguagesMax);
        await ctrl.save(options: options, online: true);
        final sent = verify(() => api.save(captureAny())).captured.single as ProfileSubmission;
        expect(sent.avatarPresetId, expectedId);
      });
    }

    testWidgets('bouncing back onto a personal photo preserves it instead of overwriting with a preset', (
      tester,
    ) async {
      await pumpWithCamera(tester);
      await tester.tap(find.bySemanticsLabel(en.profileAddPhoto));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.profileTakePhoto));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(en.cameraShutter));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(tester.element(find.byType(BasicProfileScreen)));
      expect(container.read(basicProfileControllerProvider).avatar, isA<AvatarReady>());

      final carousel = find.byKey(const ValueKey('profile-avatar-presets'));
      await tester.drag(carousel, const Offset(-10, 0));
      await tester.pumpAndSettle();
      expect(container.read(basicProfileControllerProvider).avatar, isA<AvatarReady>());
    });

    testWidgets('an opposite-gender saved preset draft is replaced by the current gender default', (tester) async {
      final drafts = _FakeDrafts();
      final femaleOptions = ProfileOptions.fromJson(
        _optionsJson()..['avatar'] = {'max_dimension': 512, 'max_bytes': 100000, 'gender': 'FEMALE'},
      );
      final api = _FakeProfileApi();
      when(api.accountId).thenAnswer((_) async => 'user-1');
      when(api.options).thenAnswer((_) async => femaleOptions);
      final maleBytes = File('assets/avatars/v1-male-02.webp').readAsBytesSync();
      when(() => drafts.restore('user-1')).thenAnswer((_) async => SavedAvatarDraft(preview: maleBytes, presetId: 'v1-male-02'));
      when(() => drafts.clear('user-1')).thenAnswer((_) async {});
      await pumpScreen(tester, api, overrides: [avatarDraftRepositoryProvider.overrideWithValue(drafts)]);
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(tester.element(find.byType(BasicProfileScreen)));
      expect(
        container.read(basicProfileControllerProvider).avatar,
        isA<AvatarPreset>().having((a) => a.presetId, 'replaced female default', 'v1-female-01'),
      );
      verify(() => drafts.clear('user-1')).called(1);
    });
  });
}
