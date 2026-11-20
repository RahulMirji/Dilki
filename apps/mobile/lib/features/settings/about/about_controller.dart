import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/settings/about/data/app_info_repository.dart';
import 'package:dilki_mobile/features/startup/startup.dart' show compareVersions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// The build number shown next to the version ("build 112"); null when the platform has none.
final appBuildProvider = FutureProvider<String?>((ref) async {
  final build = (await PackageInfo.fromPlatform()).buildNumber;
  return build.isEmpty ? null : build;
});

/// The update check under the version.
sealed class UpdateCheck {
  const UpdateCheck();
}

class UpdateIdle extends UpdateCheck {
  const UpdateIdle();
}

class UpdateChecking extends UpdateCheck {
  const UpdateChecking();
}

class UpdateAvailable extends UpdateCheck {
  const UpdateAvailable(this.version);

  final String version;
}

class UpdateLatest extends UpdateCheck {
  const UpdateLatest();
}

sealed class AboutState {
  const AboutState();
}

class AboutLoading extends AboutState {
  const AboutLoading();
}

class AboutFailed extends AboutState {
  const AboutFailed(this.failure);

  final AppFailure failure;
}

class AboutLoaded extends AboutState {
  const AboutLoaded({required this.info, this.update = const UpdateIdle()});

  final AppInfo info;
  final UpdateCheck update;
}

/// Loads 63's company, contact and legal details, and runs "Check for update" (it reads the app
/// info again and compares `latest_version` with this build's version).
class AboutController extends Notifier<AboutState> {
  @override
  AboutState build() {
    unawaited(Future.microtask(load));
    return const AboutLoading();
  }

  AppInfoRepository get _repo => ref.read(appInfoRepositoryProvider);

  Future<void> load() async {
    state = const AboutLoading();
    try {
      final info = await _repo.load();
      if (ref.mounted) state = AboutLoaded(info: info);
    } on Object catch (e) {
      if (ref.mounted) state = AboutFailed(AppFailure.from(e));
    }
  }

  /// Returns false when the check failed (the button comes back so the user can try again).
  Future<bool> checkForUpdate() async {
    final s = state;
    if (s is! AboutLoaded || s.update is UpdateChecking) return true;
    state = AboutLoaded(info: s.info, update: const UpdateChecking());
    try {
      final info = await _repo.load();
      final latest = info.latestVersion;
      final update = latest != null && compareVersions(latest, ref.read(appVersionProvider)) > 0
          ? UpdateAvailable(latest)
          : const UpdateLatest();
      if (ref.mounted) state = AboutLoaded(info: info, update: update);
      return true;
    } on Object catch (_) {
      if (ref.mounted) state = AboutLoaded(info: s.info);
      return false;
    }
  }
}

final aboutControllerProvider = NotifierProvider.autoDispose<AboutController, AboutState>(AboutController.new);
