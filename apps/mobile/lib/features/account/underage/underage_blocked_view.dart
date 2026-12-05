import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/art_assets.g.dart';
import 'package:dilki_mobile/shared/art/art_image.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/under_action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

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
    return DilkiBackground(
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
                  DilkiButton(label: l.underageReadPolicy, kind: DilkiButtonKind.secondary, onPressed: onReadPolicy),
                  if (onContactSupport != null)
                    DilkiButton(
                      label: l.underageContactSupport,
                      kind: DilkiButtonKind.secondary,
                      onPressed: onContactSupport,
                    ),
                  DilkiButton(label: l.underageLogOut, kind: DilkiButtonKind.ghost, onPressed: onLogOut),
                ],
              ),
              builder: (context, endPadding) => NavigationScrollView(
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
