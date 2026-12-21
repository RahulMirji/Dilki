import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/env/app_environment.dart';
import 'package:dilki_mobile/features/calls/platform/call_platform.dart';
import 'package:dilki_mobile/features/calls/platform/call_push.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  for (final flavor in ['dev', 'staging', 'prod', 'production', '']) {
    test('$flavor keeps calling and push within the test boundary', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final environment = AppEnvironment(
        flavor: flavor,
        apiBaseUrl: 'https://api-stg.dilki.in/v1',
        voiceCalls: true,
        backgroundCalls: true,
        callPush: true,
      );
      final container = ProviderContainer(overrides: [
        appEnvironmentProvider.overrideWithValue(environment),
      ]);
      addTearDown(container.dispose);
      final enabled = flavor == 'dev' || flavor == 'staging';
      expect(environment.testCallingEnabled, enabled);
      expect(container.read(callPushEnabledProvider), enabled);
      expect(container.read(androidBackgroundCallsProvider), enabled);
    });
  }

  for (final flag in ['voice', 'background', 'push']) {
    test('staging honors the disabled $flag flag', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final container = ProviderContainer(overrides: [
        appEnvironmentProvider.overrideWithValue(AppEnvironment(
          flavor: 'staging',
          apiBaseUrl: 'https://api-stg.dilki.in/v1',
          voiceCalls: flag != 'voice',
          backgroundCalls: flag != 'background',
          callPush: flag != 'push',
        )),
      ]);
      addTearDown(container.dispose);
      expect(container.read(callPushEnabledProvider), flag == 'background');
      expect(container.read(androidBackgroundCallsProvider), flag == 'push');
    });
  }

  test('staging does not enable Android delivery on iOS', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final container = ProviderContainer(overrides: [
      appEnvironmentProvider.overrideWithValue(const AppEnvironment(
        flavor: 'staging',
        apiBaseUrl: 'https://api-stg.dilki.in/v1',
        voiceCalls: true,
        backgroundCalls: true,
        callPush: true,
      )),
    ]);
    addTearDown(container.dispose);
    expect(container.read(callPushEnabledProvider), false);
    expect(container.read(androidBackgroundCallsProvider), false);
  });
}
