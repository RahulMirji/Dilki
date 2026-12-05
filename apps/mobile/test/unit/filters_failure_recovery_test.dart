import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_repository.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_controller.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/hosts/hosts_fixtures.dart';
import '../support/frame_harness.dart';

class _Filters implements HostsRepository {
  AppFailure? failure;
  @override
  Future<HostFilters> filters() async {
    if (failure case final error?) throw error;
    return sampleFilters();
  }

  @override
  Future<HostProfile> profile(String id) async => throw UnimplementedError();
  @override
  Future<void> setFavorite(String id, {required bool favorite}) async => throw UnimplementedError();
}

void main() {
  for (final failure in <AppFailure>[
    const NetworkFailure(),
    const NetworkFailure(timedOut: true),
    const ApiFailure(status: 403, code: 'FORBIDDEN'),
    const ApiFailure(status: 404, code: 'NOT_FOUND'),
    const ApiFailure(status: 429, code: 'RATE_LIMITED'),
    const ApiFailure(status: 503, code: 'UNAVAILABLE'),
  ]) {
    test('filters preserve $failure and draft selections across retries', () async {
      final repository = _Filters()..failure = failure;
      final c = ProviderContainer(overrides: [hostsRepositoryProvider.overrideWithValue(repository)]);
      addTearDown(c.dispose);
      c.listen(filterSearchControllerProvider, (_, _) {});
      await pumpEventQueue();
      final ctrl = c.read(filterSearchControllerProvider.notifier);
      expect((c.read(filterSearchControllerProvider).load as FiltersFailed).failure, same(failure));
      ctrl.setMode(CallModeFilter.voice);
      ctrl.toggleLanguage('kn');
      repository.failure = null;
      await ctrl.load();
      final state = c.read(filterSearchControllerProvider);
      expect(state.load, isA<FiltersReady>());
      expect(state.mode, CallModeFilter.voice);
      expect(state.languages, {'kn'});
      expect(state.failure, isNull);
    });

    testWidgets('filters explain $failure with a working close and cause-specific retry', (t) async {
      final l = lookupAppLocalizations(const Locale('en'));
      var closes = 0, retries = 0;
      await pumpFrame(
        t,
        Scaffold(
          body: DilkiBackground(
            child: FilterSearchView(
              state: FilterSearchState(load: FiltersFailed(failure: failure)),
              online: true,
              onClose: () => closes++,
              onMode: (_) {},
              onLanguage: (_) {},
              onShowAllLanguages: () {},
              onAgeGroup: (_) {},
              onApply: () {},
              onReset: () {},
              onRetry: () => retries++,
            ),
          ),
        ),
        size: const Size(320, 640),
      );
      final message = FailureMessage.resolve(l, failure: failure, title: l.hostsFiltersLoadFailedTitle, online: true);
      expect(find.text(message.body), findsOneWidget);
      expect(find.text(l.hostsTryAgain), message.retryable ? findsOneWidget : findsNothing);
      if (message.retryable) {
        await t.tap(find.widgetWithText(DilkiButton, l.hostsTryAgain));
        expect(retries, 1);
      }
      await t.tap(find.widgetWithText(DilkiButton, l.hostsClose));
      expect(closes, 1);
      expect(t.takeException(), isNull);
    });
  }

  test('transient filters refresh retains options and cancellation does not raise a new error', () async {
    final repository = _Filters();
    final c = ProviderContainer(overrides: [hostsRepositoryProvider.overrideWithValue(repository)]);
    addTearDown(c.dispose);
    c.listen(filterSearchControllerProvider, (_, _) {});
    await pumpEventQueue();
    final previous = c.read(filterSearchControllerProvider).load;
    final ctrl = c.read(filterSearchControllerProvider.notifier);
    repository.failure = const NetworkFailure(timedOut: true);
    await ctrl.load();
    expect(c.read(filterSearchControllerProvider).load, same(previous));
    expect(c.read(filterSearchControllerProvider).failure, same(repository.failure));
    repository.failure = null;
    await ctrl.load();
    repository.failure = const CancelledFailure();
    await ctrl.load();
    expect(c.read(filterSearchControllerProvider).load, isA<FiltersReady>());
    expect(c.read(filterSearchControllerProvider).failure, isNull);
    expect(c.read(filterSearchControllerProvider).refreshing, isFalse);
  });
}
