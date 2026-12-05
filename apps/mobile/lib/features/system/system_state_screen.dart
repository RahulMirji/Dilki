import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/features/startup/startup.dart';
import 'package:dilki_mobile/features/system/external_links.dart';
import 'package:dilki_mobile/features/system/system_check_controller.dart';
import 'package:dilki_mobile/features/system/system_state_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

/// 64 Global System States, opened by the launch checks (`startup.dart`) with
/// `reason` No-Internet, Server-Error (plus the API error `code`), Maintenance, Force-Update or
/// Region-Unavailable. Blocking: no back button.
///
/// Retry runs the launch checks again and goes where they point; Maintenance does that by
/// itself every `maintenance.retry_after` from `GET /config`.
class SystemStateScreen extends ConsumerStatefulWidget {
  const SystemStateScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  ConsumerState<SystemStateScreen> createState() => _SystemStateScreenState();
}

class _SystemStateScreenState extends ConsumerState<SystemStateScreen> {
  Timer? _autoRetry;

  SystemStateKind get _kind => systemStateKindOf(widget.params['reason']);

  @override
  void initState() {
    super.initState();
    _scheduleAutoRetry();
  }

  @override
  void dispose() {
    _autoRetry?.cancel();
    super.dispose();
  }

  void _scheduleAutoRetry() {
    _autoRetry?.cancel();
    if (_kind != SystemStateKind.maintenance) return;
    final every = ref.read(remoteConfigProvider).value?.maintenance.retryAfter;
    if (every != null) _autoRetry = Timer(every, _recheck);
  }

  /// True when [decision] is the state this screen already shows.
  bool _isCurrent(StartupDecision decision) {
    final reason = widget.params['reason'];
    final rest = {...widget.params}..remove('reason');
    return decision is OpenScreen &&
        decision.screenId == '64' &&
        decision.reason == reason &&
        mapEquals(decision.params, rest);
  }

  Future<void> _recheck() async {
    _autoRetry?.cancel();
    final decision = await ref.read(systemCheckProvider.notifier).recheck();
    if (decision == null || !mounted) return;
    if (_isCurrent(decision)) {
      _scheduleAutoRetry();
    } else {
      goToDecision(context, decision);
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(remoteConfigProvider).value;
    final checking = ref.watch(systemCheckProvider).checking;
    final code = widget.params['code'];
    final store = storeLink(config);
    final support = config?.links['support'];

    final SystemStateUi state = switch (_kind) {
      SystemStateKind.noInternet => NoInternetUi(retrying: checking),
      SystemStateKind.serverError => ServerErrorUi(code: code, retrying: checking),
      SystemStateKind.maintenance => MaintenanceUi(
        message: config?.maintenance.message,
        eta: config?.maintenance.eta,
        retryEvery: config?.maintenance.retryAfter,
      ),
      SystemStateKind.forceUpdate => const ForceUpdateUi(),
      SystemStateKind.regionUnavailable => const RegionUnavailableUi(),
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SystemStateView(
          state: state,
          onRetry: () => unawaited(_recheck()),
          onOpenSettings: () => unawaited(openAppSettings()),
          onCopyCode: code == null ? null : () => unawaited(Clipboard.setData(ClipboardData(text: code))),
          onUpdate: store == null ? null : () => unawaited(openExternalLink(store)),
          onContactSupport: support == null ? null : () => unawaited(openExternalLink(support)),
        ),
      ),
    );
  }
}
