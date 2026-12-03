import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_controller.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_view.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 14 Filters.
class FilterSearchScreen extends ConsumerWidget {
  const FilterSearchScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goScreen('13');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(filterSearchControllerProvider);
    final ctrl = ref.read(filterSearchControllerProvider.notifier);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: DilkiBackground(
        child: FilterSearchView(
          state: s,
          online: isOnline(ref),
          onClose: () => _close(context),
          onMode: ctrl.setMode,
          onLanguage: ctrl.toggleLanguage,
          // The full list is the same API list; the sheet already shows every language.
          onShowAllLanguages: () {},
          onAgeGroup: ctrl.toggleAgeGroup,
          onApply: () {
            ctrl.apply();
            _close(context);
          },
          onReset: ctrl.reset,
          onRetry: ctrl.load,
        ),
      ),
    );
  }
}
