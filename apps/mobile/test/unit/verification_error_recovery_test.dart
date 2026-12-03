import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/features/verification/video/video_camera.dart';
import 'package:dilki_mobile/features/verification/video/video_controller.dart';
import 'package:dilki_mobile/features/verification/video/video_preparer.dart';
import 'package:dilki_mobile/features/verification/video/video_screen.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/camera/camera_permission.dart';
import 'package:dilki_mobile/shared/camera/live_camera.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import '../support/camera_fakes.dart';
import '../support/frame_harness.dart';

const _language = ScriptLanguage(code: 'en', name: 'English', nativeName: 'English');

class _Repo implements VerificationRepository {
  AppFailure? submitFailure = const ApiFailure(status: 503, code: 'SERVICE_UNAVAILABLE');
  int submissions = 0;
  final received = <Uint8List>[];
  @override
  Future<ScriptLanguages> scriptLanguages() async => const ScriptLanguages(options: [_language], defaultCode: 'en');
  @override
  Future<VideoChallenge> challenge(String language) async => VideoChallenge(
    challengeId: 'local-controlled-challenge',
    language: language,
    sentences: const ['This is a controlled verification recording.'],
    duration: const Duration(seconds: 1),
    attemptsLeft: 3,
  );
  @override
  Future<void> submitVideo({
    required String challengeId,
    required Uint8List bytes,
    required String contentType,
    required void Function(double) onProgress,
  }) async {
    submissions++;
    received.add(bytes);
    if (submitFailure case final failure?) throw failure;
  }

  @override
  Future<ApplicationStatus> applicationStatus() async => ApplicationStatus.none;
  @override
  Future<HostLanguages> languages() => throw UnimplementedError();
  @override
  Future<void> saveLanguages(List<String> codes) => throw UnimplementedError();
}

class _Camera implements VideoCamera {
  bool failOpen = false;
  int opens = 0;
  @override
  Future<void> open() async {
    opens++;
    if (failOpen) throw StateError('Controlled native camera failure');
  }

  @override
  Widget buildPreview() => const ColoredBox(color: AppColors.slate);
  @override
  Future<void> startRecording() async {}
  @override
  Future<List<int>> stopRecording() async => [1, 2, 3];
  @override
  Future<void> discardRecording() async {}
  @override
  Future<void> close() async {}
  @override
  Stream<FacePresence> get faces => const Stream.empty();
}

class _Permissions implements DevicePermissions {
  @override
  Future<PermissionAnswer> status(AppPermission p) async => PermissionAnswer.granted;
  @override
  Future<PermissionAnswer> request(AppPermission p) async => PermissionAnswer.granted;
  @override
  Future<void> openSettings() async {}
}

class _Preparer implements VerificationVideoPreparer {
  @override
  Future<Uint8List> prepare(Uint8List bytes) async => bytes;
  @override
  Future<void> cancel() async {}
}

class _Locale extends LocaleController {
  @override
  Locale build() => const Locale('en');
}

Future<void> _capture(WidgetTester t, String name) async {
  final directory = Platform.environment['DILKI_VERIFICATION_ERROR_CAPTURES'];
  if (directory == null || directory.isEmpty) return;
  final frame = await captureFrame(t);
  await t.runAsync(() async {
    final file = File('$directory/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(image.encodePng(frame));
  });
}

Finder _button(String label) => find.byWidgetPredicate((w) => w is DilkiButton && w.label == label);
void main() {
  testWidgets('controller-driven upload failure exposes complete recovery copy', (t) async {
    final repo = _Repo();
    final camera = _Camera();
    await pumpFrame(
      t,
      const VideoScreen(),
      overrides: [
        verificationRepositoryProvider.overrideWithValue(repo),
        videoCameraProvider.overrideWithValue(camera),
        verificationVideoPreparerProvider.overrideWithValue(_Preparer()),
        cameraPermissionProvider.overrideWithValue(FakeCameraPermission(CameraAccess.granted)),
        devicePermissionsProvider.overrideWithValue(_Permissions()),
        localeControllerProvider.overrideWith(_Locale.new),
        onlineProvider.overrideWith((ref) => Stream.value(true)),
      ],
    );
    final c = ProviderScope.containerOf(frameContext());
    final ctrl = c.read(videoControllerProvider.notifier);
    expect(c.read(videoControllerProvider), isA<VideoReady>());
    await ctrl.record();
    for (var i = 0; i < 4; i++) {
      await ctrl.tick();
    }
    await t.pump();
    expect(c.read(videoControllerProvider), isA<VideoReview>());
    await ctrl.submit();
    await settleAssets(t);
    await t.pump(const Duration(milliseconds: 250));
    expect(c.read(videoControllerProvider), isA<VideoUploadFailed>());
    await _capture(t, 'upload-server-initial');
    final l = AppLocalizations.of(frameContext());
    expect(find.text(l.failureServerBody), findsOneWidget);
    expect(t.getRect(find.text(l.failureServerBody)).bottom, lessThan(844));
    expect(t.getRect(_button(l.verifyVideoRetake)).bottom, lessThan(844));
    await t.ensureVisible(_button(l.verifyVideoRetake));
    await settleAssets(t);
    await t.pump(const Duration(milliseconds: 250));
    await _capture(t, 'upload-server-actions');
    final bannerScrolls = find.ancestor(
      of: find.byType(FailureStateCard),
      matching: find.byType(SingleChildScrollView),
    );
    expect(
      bannerScrolls,
      findsOneWidget,
      reason: 'Recovery copy must share the page scroll, without a clipped inner viewport.',
    );
    expect(t.takeException(), isNull);
  });
}
