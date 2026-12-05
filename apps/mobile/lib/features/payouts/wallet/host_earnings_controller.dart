import 'dart:async';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/data/host_earnings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HostEarningsState {
  const HostEarningsState({
    this.period = EarningsPeriod.today,
    this.report,
    this.loading = true,
    this.loadingMore = false,
    this.failure,
    this.pageFailed = false,
  });
  final EarningsPeriod period;
  final HostEarningsReport? report;
  final bool loading, loadingMore, pageFailed;
  final AppFailure? failure;
}

class HostEarningsController extends Notifier<HostEarningsState> {
  int _generation = 0;
  @override
  HostEarningsState build() {
    ref.watch(chatAccountProvider);
    Timer? refresh;
    final subscription = ref.watch(chatEventsProvider).events.listen((event) {
      if (event is WalletUpdated) {
        refresh ??= Timer(const Duration(seconds: 1), () {
          refresh = null;
          if (ref.mounted) unawaited(load());
        });
      }
    });
    ref.listen(onlineProvider, (previous, next) {
      if (previous?.value == false && next.value == true) unawaited(load());
    });
    ref.onDispose(() {
      _generation++;
      refresh?.cancel();
      unawaited(subscription.cancel());
    });
    unawaited(Future.microtask(load));
    return const HostEarningsState();
  }

  Future<void> load([EarningsPeriod? selected]) async {
    final period = selected ?? state.period, generation = ++_generation;
    final previous = period == state.period ? state.report : null;
    state = HostEarningsState(period: period, report: previous);
    try {
      final report = await ref.read(hostEarningsRepositoryProvider).list(period);
      if (ref.mounted && generation == _generation) {
        state = HostEarningsState(period: period, report: report, loading: false);
      }
    } on Object catch (error) {
      if (ref.mounted && generation == _generation) {
        state = HostEarningsState(period: period, report: previous, loading: false, failure: AppFailure.from(error));
      }
    }
  }

  Future<void> loadMore() async {
    final report = state.report;
    if (state.loading || state.loadingMore || report == null || report.nextCursor == null) return;
    final generation = _generation, period = state.period;
    state = HostEarningsState(period: period, report: report, loading: false, loadingMore: true);
    try {
      final next = await ref.read(hostEarningsRepositoryProvider).list(period, cursor: report.nextCursor);
      if (!ref.mounted || generation != _generation) return;
      final seen = report.items.map((entry) => entry.id).toSet();
      state = HostEarningsState(
        period: period,
        loading: false,
        report: report.withPage([...report.items, ...next.items.where((entry) => seen.add(entry.id))], next.nextCursor),
      );
    } on Object {
      if (ref.mounted && generation == _generation) {
        state = HostEarningsState(period: period, report: report, loading: false, pageFailed: true);
      }
    }
  }
}

final hostEarningsControllerProvider = NotifierProvider.autoDispose<HostEarningsController, HostEarningsState>(
  HostEarningsController.new,
);
