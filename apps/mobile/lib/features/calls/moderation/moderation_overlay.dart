import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/calls/data/calls_models.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/art/icon_hero.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/layout/action_area.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// 38 Moderation Overlay (`moderation()` in `_gen/screens_f.py`), driven by a
/// `moderation.warning` event's [level].
///
/// [ModerationLevel.warning] and [ModerationLevel.ownCameraFlagged] are a frosted card centered
/// over the call (19 draws the blurred video, header and controls behind it); "I understand"
/// calls [onUnderstand] and the call carries on with the video blurred.
/// [ModerationLevel.terminated] is a full screen on the Frndu background; OK calls [onOk]
/// (the call summary, 23).
class ModerationOverlay extends StatelessWidget {
  const ModerationOverlay({super.key, required this.level, required this.onUnderstand, required this.onOk});

  final ModerationLevel level;
  final VoidCallback onUnderstand;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (level == ModerationLevel.terminated) return _Terminated(title: l.moderationTerminatedTitle, onOk: onOk);
    final body = level == ModerationLevel.warning ? l.moderationWarningBody : l.moderationOwnCameraBody;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Semantics(
          liveRegion: true,
          container: true,
          explicitChildNodes: true,
          child: Glass(
            radius: 24,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ExcludeSemantics(
                    child: Center(child: LucideIcon(LucideGlyph.shieldAlert, size: 32, color: AppColors.warning)),
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    header: true,
                    child: FText(l.moderationTitle, style: AppText.h3, align: TextAlign.center),
                  ),
                  const SizedBox(height: 8),
                  FText(body, style: AppText.body, align: TextAlign.center),
                  const SizedBox(height: 24),
                  FrnduButton(label: l.moderationUnderstand, onPressed: onUnderstand),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Terminated extends StatelessWidget {
  const _Terminated({required this.title, required this.onOk});

  final String title;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FrnduBackground(
      child: LayoutBuilder(
        builder: (context, c) {
          final shift = (c.maxHeight - 844) / 2;
          return Stack(
            children: [
              Positioned(
                left: c.maxWidth / 2 - 56,
                top: 230 - 56 + shift,
                child: const IconHero(
                  glyph: LucideGlyph.shieldAlert,
                  color: AppColors.warning,
                  background: AppColors.coralTint,
                  iconSize: 64,
                ),
              ),
              Positioned(
                left: (c.maxWidth - 320) / 2,
                width: 320,
                top: 350 + shift,
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: Column(
                    children: [
                      Semantics(
                        header: true,
                        child: FText(title, style: AppText.h2, align: TextAlign.center),
                      ),
                      const SizedBox(height: 8),
                      FText(l.moderationTerminatedBody, style: AppText.body, align: TextAlign.center),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ActionArea(
                  children: [FrnduButton(label: l.moderationOk, onPressed: onOk)],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
