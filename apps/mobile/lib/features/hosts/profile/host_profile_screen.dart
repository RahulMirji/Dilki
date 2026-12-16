import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_controller.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_view.dart';
import 'package:dilki_mobile/shared/data/host_photo_image.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 16 Host Profile. `params['id']` is the host ID (survives process death in the query).
class HostProfileScreen extends ConsumerStatefulWidget {
  const HostProfileScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  ConsumerState<HostProfileScreen> createState() => _HostProfileScreenState();
}

class _HostProfileScreenState extends ConsumerState<HostProfileScreen> with WidgetsBindingObserver {
  final _scroll = ScrollController();
  Timer? _presence;

  /// Routes to 16 always carry the host id (`pushScreen('16', params: {'id': ...})`).
  String get _id => widget.params['id']!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startPresence();
  }

  void _startPresence() {
    _presence?.cancel();
    _presence = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent != false) {
        unawaited(ref.read(hostProfileControllerProvider(_id).notifier).pollPresence());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _presence?.cancel();
    if (state == AppLifecycleState.resumed) {
      _startPresence();
      if (ModalRoute.of(context)?.isCurrent != false) {
        ref.invalidate(hostPhotoProvider);
        unawaited(ref.read(hostProfileControllerProvider(_id).notifier).refresh());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _presence?.cancel();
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
    await showDilkiSheet<void>(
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
    ref.listen(onlineProvider, (previous, next) {
      if (previous?.value == false &&
          next.value == true &&
          (WidgetsBinding.instance.lifecycleState == null ||
              WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) &&
          ModalRoute.of(context)?.isCurrent != false) {
        ref.invalidate(hostPhotoProvider);
        unawaited(ref.read(hostProfileControllerProvider(_id).notifier).refresh());
      }
    });
    final provider = hostProfileControllerProvider(_id);
    final s = ref.watch(provider);
    final ctrl = ref.read(provider.notifier);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: HostProfileView(
          key: ValueKey(_id),
          state: s,
          preview: widget.params['preview'] == 'true',
          online: isOnline(ref),
          scrollController: _scroll,
          photoOf: (url) => hostPhotoImage(ref, url),
          onBack: _back,
          onFavorite: ctrl.toggleFavorite,
          onMore: _more,
          // The intro clip player is not designed yet (no frame); the pill is inline.
          onPlayIntro: () {},
          onReadMore: ctrl.expandBio,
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
