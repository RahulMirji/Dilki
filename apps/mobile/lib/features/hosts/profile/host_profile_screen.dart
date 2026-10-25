import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/hosts/profile/host_profile_controller.dart';
import 'package:frndu_mobile/features/hosts/profile/host_profile_view.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';
import 'package:go_router/go_router.dart';

/// 16 Host Profile. `params['id']` is the host ID (survives process death in the query).
class HostProfileScreen extends ConsumerStatefulWidget {
  const HostProfileScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  ConsumerState<HostProfileScreen> createState() => _HostProfileScreenState();
}

class _HostProfileScreenState extends ConsumerState<HostProfileScreen> {
  final _scroll = ScrollController();

  /// Routes to 16 always carry the host id (`pushScreen('16', params: {'id': ...})`).
  String get _id => widget.params['id']!;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goScreen('13');
    }
  }

  Future<void> _more() async {
    await showFrnduSheet<void>(
      context,
      builder: (sheetContext) => HostOverflowSheet(
        onReport: () {
          Navigator.of(sheetContext).pop();
          unawaited(context.pushScreen<void>('39', params: {'host': _id}));
        },
        onBlock: () {
          Navigator.of(sheetContext).pop();
          unawaited(context.pushScreen<void>('39', params: {'host': _id, 'action': 'block'}));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = hostProfileControllerProvider(_id);
    final s = ref.watch(provider);
    final ctrl = ref.read(provider.notifier);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: HostProfileView(
          state: s,
          online: isOnline(ref),
          now: ref.read(clockProvider)(),
          scrollController: _scroll,
          photoOf: NetworkImage.new,
          onBack: _back,
          onFavorite: ctrl.toggleFavorite,
          onMore: _more,
          // The intro clip player is not designed yet (no frame); the pill is inline.
          onPlayIntro: () {},
          onReadMore: ctrl.expandBio,
          // Paging the reviews: next page endpoint pending (contract question).
          onShowMoreReviews: () {},
          onMessage: () {
            if (ctrl.message()) unawaited(context.pushScreen<void>('28', params: {'host': _id}));
          },
          onCall: (mode) async {
            final target = ctrl.call(mode);
            if (target == null) return;
            if (target == '30') {
              await Future<void>.delayed(HostProfileController.toastDuration);
              if (!context.mounted) return;
            }
            await context.pushScreen<void>(target, params: {'host': _id, 'mode': mode.name});
          },
          onRetry: ctrl.load,
        ),
      ),
    );
  }
}
