import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/art/art_assets.g.dart';
import 'package:frndu_mobile/shared/art/art_image.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/layout/action_area.dart';
import 'package:frndu_mobile/shared/widgets/layout/under_action_area.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// 06.1 Under-18 Blocked, drawn from its inputs (see `UnderageBlockedScreen` for the wiring):
/// the shield 40 px under the status bar, the centred heading and text, and the actions
/// (no primary button, no back).
class UnderageBlockedView extends StatelessWidget {
  const UnderageBlockedView({
    super.key,
    required this.message,
    required this.onReadPolicy,
    required this.onContactSupport,
    required this.onLogOut,
  });

  /// The text under the heading. An input so the Long-Text frame can check longer copy.
  final String message;
  final VoidCallback onReadPolicy;

  /// Null hides Contact Support (the config has no age verification link).
  final VoidCallback? onContactSupport;
  final VoidCallback onLogOut;

  /// The generator wraps the H1 with its approximate width table, which runs wider than the
  /// real glyphs; 330 keeps the frame's line breaks (as on 03A).
  static const headingWidth = 330.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FrnduBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: MediaQuery.paddingOf(context).top + 40),
          // The content runs on behind the actions to the bottom edge, ending 24 px above them.
          Expanded(
            child: UnderActionArea(
              gap: 24,
              actions: ActionArea(
                children: [
                  FrnduButton(label: l.underageReadPolicy, kind: FrnduButtonKind.secondary, onPressed: onReadPolicy),
                  if (onContactSupport != null)
                    FrnduButton(
                      label: l.underageContactSupport,
                      kind: FrnduButtonKind.secondary,
                      onPressed: onContactSupport,
                    ),
                  FrnduButton(label: l.underageLogOut, kind: FrnduButtonKind.ghost, onPressed: onLogOut),
                ],
              ),
              builder: (context, endPadding) => SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(24, 0, 24, endPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const HeroArt(ArtAssets.heroShield, height: 160),
                    const SizedBox(height: 24),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: headingWidth),
                        child: Semantics(
                          header: true,
                          child: FText(l.underageHeading, style: AppText.h1, align: TextAlign.center),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FText(message, style: AppText.body, align: TextAlign.center),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
