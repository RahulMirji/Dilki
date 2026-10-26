import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/match/quick_match/quick_match_controller.dart';
import 'package:frndu_mobile/features/match/quick_match/quick_match_view.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';

/// Opens 13.1 Quick Match Picker over 13. Start Matching opens 15 with the chosen mode;
/// Recharge opens 30.
Future<void> showQuickMatch(BuildContext context) =>
    showFrnduSheet<void>(context, builder: (sheet) => const _QuickMatchSheet());

class _QuickMatchSheet extends ConsumerWidget {
  const _QuickMatchSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(quickMatchControllerProvider);
    final ctrl = ref.read(quickMatchControllerProvider.notifier);
    return QuickMatchSheetView(
      selected: s.selected,
      quote: s.quote,
      offline: !isOnline(ref),
      matchLanguages: s.matchLanguages,
      onSelect: ctrl.select,
      onMatchLanguages: ctrl.setMatchLanguages,
      onStart: () {
        final mode = s.selected;
        if (!s.canStart || mode == null) return;
        Navigator.of(context).pop();
        unawaited(context.pushScreen<void>('15', params: {'mode': mode.name}));
      },
      onRecharge: () {
        Navigator.of(context).pop();
        unawaited(context.pushScreen<void>('30'));
      },
    );
  }
}
