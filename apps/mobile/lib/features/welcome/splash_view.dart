import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/art/art_assets.g.dart';
import 'package:frndu_mobile/shared/art/art_image.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/language_pill.dart';
import 'package:frndu_mobile/shared/widgets/legal_line.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

enum SplashPhase { loading, ready }

/// 01 Splash & Welcome. Loading: logo and wordmark only (at most 2 s). Ready: the welcome
/// copy, the language pill and Get Started. Low-Power looks like Ready: the design has no
/// moving background yet, so there is nothing to freeze.
///
/// Positions follow the 390 x 844 frame; the centered block moves by half of any extra or
/// missing height so it stays centered on other screens.
class SplashView extends StatelessWidget {
  const SplashView({
    super.key,
    required this.phase,
    required this.languageLabel,
    required this.onGetStarted,
    required this.onLanguage,
    required this.onTerms,
    required this.onPrivacy,
  });

  final SplashPhase phase;

  /// Name of the current app language in itself ("English", "हिन्दी").
  final String languageLabel;
  final VoidCallback onGetStarted;
  final VoidCallback onLanguage;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;

  static const _duration = Duration(milliseconds: 300);
  static const _curve = Curves.easeOutCubic;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final ready = phase == SplashPhase.ready;

    return FrnduBackground(
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final shift = (c.maxHeight - 844) / 2;
          final logo = ArtAssets.logoMark;
          final logoCenterY = (ready ? 282.0 : 380.0) + shift;
          final wordmarkTop = (ready ? 352.0 : 452.0) + shift;

          Widget fade(Widget child) => AnimatedOpacity(
            opacity: ready ? 1 : 0,
            duration: _duration,
            curve: _curve,
            child: IgnorePointer(ignoring: !ready, child: child),
          );

          return Stack(
            children: [
              // Static frame of the background animation (no motion asset exists yet).
              Positioned(left: 48, top: 190 + shift, child: fade(_dot(10, AppColors.blueTint))),
              Positioned(left: w - 390 + 333, top: 293 + shift, child: fade(_dot(7, AppColors.coralTint))),
              Positioned(left: w - 390 + 318, top: 628 + shift, child: fade(_dot(12, AppColors.blueTint))),
              AnimatedPositioned(
                duration: _duration,
                curve: _curve,
                left: w / 2 + logo.dx,
                top: logoCenterY + logo.dy,
                child: ArtImage(logo),
              ),
              AnimatedPositioned(
                duration: _duration,
                curve: _curve,
                left: 0,
                right: 0,
                top: wordmarkTop,
                child: FText(l.brandName, style: AppText.display, align: TextAlign.center),
              ),
              Positioned(
                left: (w - 330) / 2,
                width: 330,
                top: 420 + shift,
                child: fade(
                  Column(
                    children: [
                      FText(l.splashHeadline, style: AppText.display, align: TextAlign.center),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 300,
                        child: FText(l.splashDescription, style: AppText.bodyLarge, align: TextAlign.center),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 24,
                top: mq.padding.top + 4,
                child: fade(LanguagePill(label: languageLabel, onTap: onLanguage, semanticLabel: l.changeLanguage)),
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: mq.padding.bottom + 16,
                child: fade(
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FrnduButton(label: l.getStarted, onPressed: onGetStarted, iconRight: LucideGlyph.arrowRight),
                      const SizedBox(height: 14),
                      LegalLine(
                        template: l.legalAgreement(LegalLine.termsToken, LegalLine.privacyToken),
                        termsLabel: l.termsLink,
                        privacyLabel: l.privacyLink,
                        onTerms: onTerms,
                        onPrivacy: onPrivacy,
                      ),
                      const SizedBox(height: 2),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static Widget _dot(double r, Color color) => Container(
    width: r * 2,
    height: r * 2,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
