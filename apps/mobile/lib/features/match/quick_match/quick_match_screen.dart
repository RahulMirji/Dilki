import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/match/quick_match/quick_match_controller.dart';
import 'package:dilki_mobile/features/match/quick_match/quick_match_view.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens 13.1 Quick Match Picker over 13. Start Matching opens Radar (15)
/// with the selected mode and optional language preferences.
Future<void> showQuickMatch(BuildContext context) => showDilkiSheet<void>(
  context,
  builder: (sheet) => const SafeArea(bottom: false, child: SingleChildScrollView(child: _QuickMatchSheet())),
);

class _QuickMatchSheet extends ConsumerWidget {
  const _QuickMatchSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(quickMatchControllerProvider);
    final ctrl = ref.read(quickMatchControllerProvider.notifier);
    return QuickMatchSheetView(
      selected: s.selected,
      loading: s.loading,
      voiceRate: s.voiceRate,
      videoRate: s.videoRate,
      failure: s.failure,
      offline: !isOnline(ref),
      matchLanguages: s.matchLanguages,
      onRetry: ctrl.load,
      onSelect: ctrl.select,
      onMatchLanguages: ctrl.setMatchLanguages,
      onStart: () {
        final current = ref.read(quickMatchControllerProvider);
        final mode = current.selected;
        if (!current.canStart || !isOnline(ref)) return;
        Navigator.of(context).pop();
        unawaited(
          context.pushScreen<void>(
            '15',
            params: {
              'mode': mode.name,
              'languages': (current.matchLanguages ? current.languages : <String>[]).join(','),
            },
          ),
        );
      },
    );
  }
}
