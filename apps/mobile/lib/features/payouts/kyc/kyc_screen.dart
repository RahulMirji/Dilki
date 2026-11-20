import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/payouts/kyc/kyc_controller.dart';
import 'package:dilki_mobile/features/payouts/kyc/kyc_view.dart';
import 'package:dilki_mobile/features/system/external_links.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 51 KYC Status. Complete KYC and Re-upload details open 33 (`?from=51`); the status is read
/// again when 33 comes back. Verified offers Cash Out (34).
class KycScreen extends ConsumerStatefulWidget {
  const KycScreen({super.key});

  @override
  ConsumerState<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends ConsumerState<KycScreen> {
  KycController get _ctrl => ref.read(kycControllerProvider.notifier);

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: DilkiToast(message: message, glyph: LucideGlyph.alertCircle),
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          padding: EdgeInsets.zero,
        ),
      );
  }

  Future<void> _open(String id, {Map<String, String>? params}) async {
    await context.pushScreen<Object?>(id, params: params);
    if (mounted) unawaited(_ctrl.refresh());
  }

  Future<void> _act() async {
    final l = AppLocalizations.of(context);
    final result = await _ctrl.act();
    if (!mounted) return;
    switch (result) {
      case KycOpenPayout():
        await _open('33', params: const {'from': '51'});
      case KycActFailed():
        _toast(l.kycActionFailed);
      case KycDocumentRetake():
        _toast(l.kycDocumentRetake);
      case KycDocumentUnavailable():
        _toast(l.kycDocumentUnavailable);
      case KycStale() || KycDocumentSent() || KycNothing():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final online = isOnline(ref);
    final support = ref.watch(remoteConfigProvider).value?.links['support'];
    ref.listen<bool>(onlineProvider.select((v) => v.value ?? true), (was, now) {
      if (was == false && now && ref.read(kycControllerProvider) is KycFailed) unawaited(_ctrl.load());
    });
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: KycView(
          state: ref.watch(kycControllerProvider),
          deviceOnline: online,
          // 51 can be the only page (a link, or a stack replaced elsewhere): the wallet is the way back.
          onBack: () => context.canPop() ? context.pop() : context.goScreen('32'),
          onAct: () => unawaited(_act()),
          onCashOut: () => unawaited(_open('34')),
          onSupport: support == null ? null : () => unawaited(openExternalLink(support)),
          onRetry: () => unawaited(_ctrl.load()),
        ),
      ),
    );
  }
}
