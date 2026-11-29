import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/art/icon_hero.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/adaptive_scroll_body.dart';
import 'package:dilki_mobile/shared/widgets/layout/under_action_area.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// A full-screen state (`center_state()` in `_gen/screens_h.py`): the Dilki background, the
/// [IconHero] centered 250 px from the top, the H2 [title] centered in 320 px from 338, the
/// Body [body] 8 px under it, an optional [extra] 24 px under the body, and the bottom
/// [actions] in the [ActionArea].
///
/// The centered block moves by half of any extra or missing screen height (as 01 does), so it
/// stays centered on other screens; the actions stay on the bottom.
class CenterState extends StatelessWidget {
  const CenterState({
    super.key,
    required this.glyph,
    this.color = AppColors.blue,
    this.background = AppColors.blueTint,
    this.title,
    this.body,
    this.extra,
    this.actions = const [],
  });

  final LucideGlyph glyph;

  /// Icon color and the soft blob behind the hero disc.
  final Color color;
  final Color background;
  final String? title;
  final String? body;
  final Widget? extra;
  final List<Widget> actions;

  static const _heroCenter = 250.0;
  static const _heroDiameter = 112.0;
  static const _textTop = _heroCenter + 88;
  static const _textWidth = 320.0;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final body = this.body;
    final extra = this.extra;
    return DilkiBackground(
      child: LayoutBuilder(
        builder: (context, c) {
          final media = MediaQuery.of(context);
          if (c.maxHeight < 720 || media.textScaler.scale(16) > 20.8 || media.viewInsets.bottom > 0) {
            // Compact windows use measured flow so long translations cannot cross the actions.
            return SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
                child: UnderActionArea(
                  actions: actions.isEmpty ? const SizedBox.shrink() : ActionArea(children: actions),
                  builder: (context, endPadding) => AdaptiveScrollBody(
                    mainAxisAlignment: MainAxisAlignment.center,
                    padding: EdgeInsets.fromLTRB(24, 24, 24, endPadding + 24),
                    children: [
                      Semantics(
                        liveRegion: true,
                        container: true,
                        child: Column(
                          children: [
                            IconHero(glyph: glyph, color: color, background: background),
                            const SizedBox(height: 32),
                            if (title != null)
                              Semantics(
                                header: true,
                                child: FText(title, style: AppText.h2, align: TextAlign.center),
                              ),
                            if (title != null && body != null) const SizedBox(height: 8),
                            if (body != null) FText(body, style: AppText.body, align: TextAlign.center),
                            if (extra != null) ...[const SizedBox(height: 24), extra],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          final shift = (c.maxHeight - 844) / 2;
          return Stack(
            children: [
              Positioned(
                left: c.maxWidth / 2 - _heroDiameter / 2,
                top: _heroCenter - _heroDiameter / 2 + shift,
                child: IconHero(glyph: glyph, color: color, background: background),
              ),
              Positioned(
                left: (c.maxWidth - _textWidth) / 2,
                width: _textWidth,
                top: _textTop + shift,
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: Column(
                    children: [
                      if (title != null)
                        Semantics(
                          header: true,
                          child: FText(title, style: AppText.h2, align: TextAlign.center),
                        ),
                      if (title != null && body != null) const SizedBox(height: 8),
                      if (body != null) FText(body, style: AppText.body, align: TextAlign.center),
                      if (extra != null) ...[const SizedBox(height: 24), extra],
                    ],
                  ),
                ),
              ),
              if (actions.isNotEmpty) Positioned(left: 0, right: 0, bottom: 0, child: ActionArea(children: actions)),
            ],
          );
        },
      ),
    );
  }
}
