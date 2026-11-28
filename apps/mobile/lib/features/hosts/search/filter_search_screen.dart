import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_controller.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_controller.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_view.dart';
import 'package:dilki_mobile/shared/data/host_photo_image.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 14 Filter & Search.
class FilterSearchScreen extends ConsumerStatefulWidget {
  const FilterSearchScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  ConsumerState<FilterSearchScreen> createState() => _FilterSearchScreenState();
}

class _FilterSearchScreenState extends ConsumerState<FilterSearchScreen> {
  final _query = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goScreen('13');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(filterSearchControllerProvider);
    final ctrl = ref.read(filterSearchControllerProvider.notifier);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: DilkiBackground(
        child: FilterSearchView(
          state: s,
          online: isOnline(ref),
          queryController: _query,
          queryFocus: _focus,
          photoOf: (url) => hostPhotoImage(ref, url),
          onClose: _close,
          onQuery: ctrl.setQuery,
          onRecent: (q) {
            _query.text = q;
            unawaited(ctrl.searchNow(q));
          },
          onClearRecent: ctrl.clearRecent,
          onMode: ctrl.setMode,
          onLanguage: ctrl.toggleLanguage,
          // The full list is the same API list; the sheet already shows every language.
          onShowAllLanguages: () {},
          onAgeGroup: ctrl.toggleAgeGroup,
          onApply: () {
            ref
                .read(feedFiltersProvider.notifier)
                .apply(
                  FeedFilters(
                    mode: s.mode == CallModeFilter.all ? null : s.mode.wire,
                    languages: s.languages.toList()..sort(),
                  ),
                );
            _close();
          },
          onReset: ctrl.reset,
          onRetry: ctrl.load,
          onHost: (h) => context.pushScreen<void>('16', params: {'id': h.id}),
        ),
      ),
    );
  }
}
