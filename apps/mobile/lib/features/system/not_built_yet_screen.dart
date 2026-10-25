import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:frndu_mobile/core/routing/screens.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// Development stub for a screen whose UI phase has not landed yet
/// (`docs/ui_implementation_phases.md` §6.0). Debug and profile builds only; it shows the
/// screen id and the phase that builds it, and no product content. UI Phase 4 deletes it.
///
/// The strings here are developer-facing and deliberately not localized
/// (listed in `tool/content_gate_allowlist.txt`).
class NotBuiltYetScreen extends StatelessWidget {
  const NotBuiltYetScreen({super.key, required this.screenId, this.reason});

  final String screenId;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    if (kReleaseMode) return const ColoredBox(color: AppColors.cream);
    final phase = ScreenIds.phaseOf[screenId];
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: FrnduBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top),
            FrnduTopBar(
              leading: canPop
                  ? TopBarButton(
                      glyph: LucideGlyph.arrowLeft,
                      onTap: () => Navigator.of(context).maybePop(),
                      semanticLabel: 'Back',
                    )
                  : null,
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FText('Screen $screenId', style: AppText.h2, align: TextAlign.center),
                      const SizedBox(height: 8),
                      FText(
                        phase == null
                            ? 'Not part of the Launch design set.'
                            : 'Built in UI Phase $phase. This is a development stub.',
                        style: AppText.body,
                        align: TextAlign.center,
                      ),
                      if (reason != null) ...[
                        const SizedBox(height: 8),
                        FText('State: $reason', style: AppText.caption, align: TextAlign.center),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
