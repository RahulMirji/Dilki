import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/brand_art.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/language_pill.dart';
import 'package:dilki_mobile/shared/widgets/legal_line.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

enum SplashPhase { loading, ready }

/// 01 Splash & Welcome. Loading shows the logo and wordmark. Ready places the welcome
/// content in the upper part of the screen, with Get Started directly after the description.
/// Back and language share one header over one continuous background canvas.
/// Low-Power looks like Ready: the design has no moving background yet, so there is nothing to freeze.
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

    Widget fade(Widget child) => AnimatedOpacity(
      opacity: ready ? 1 : 0,
      duration: _duration,
      curve: _curve,
      child: IgnorePointer(ignoring: !ready, child: child),
    );

    final brand = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Image.asset(BrandArt.mark, width: 168, height: 124, fit: BoxFit.contain)),
        const SizedBox(height: 16),
        FText(l.brandName, style: AppText.display, align: TextAlign.center),
      ],
    );

    return DilkiBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: mq.padding.top),
          DilkiTopBar(
            trailing: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: fade(LanguagePill(label: languageLabel, onTap: onLanguage, semanticLabel: l.changeLanguage)),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                fit: StackFit.expand,
                children: [
                  // Static frame of the background animation (no motion asset exists yet).
                  Positioned(left: 24, top: constraints.maxHeight * 0.2, child: fade(_dot(10, AppColors.blueTint))),
                  Positioned(right: 24, top: constraints.maxHeight * 0.43, child: fade(_dot(7, AppColors.coralTint))),
                  Positioned(right: 48, top: constraints.maxHeight * 0.74, child: fade(_dot(12, AppColors.blueTint))),
                  AnimatedSwitcher(
                    duration: _duration,
                    switchInCurve: _curve,
                    switchOutCurve: _curve,
                    layoutBuilder: (current, previous) =>
                        Stack(fit: StackFit.expand, children: [...previous, ?current]),
                    child: ready
                        ? SingleChildScrollView(
                            key: const ValueKey(SplashPhase.ready),
                            physics: const ClampingScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(
                              24,
                              (constraints.maxHeight * 0.19).clamp(48.0, 160.0),
                              24,
                              mq.padding.bottom + 24,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                brand,
                                const SizedBox(height: 24),
                                Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 330),
                                    child: FText(l.splashHeadline, style: AppText.display, align: TextAlign.center),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 300),
                                    child: FText(
                                      l.splashDescription,
                                      style: AppText.bodyLarge,
                                      align: TextAlign.center,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                DilkiButton(
                                  label: l.getStarted,
                                  onPressed: onGetStarted,
                                  iconRight: LucideGlyph.arrowRight,
                                ),
                                const SizedBox(height: 12),
                                LegalLine(
                                  template: l.legalAgreement(LegalLine.termsToken, LegalLine.privacyToken),
                                  termsLabel: l.termsLink,
                                  privacyLabel: l.privacyLink,
                                  onTerms: onTerms,
                                  onPrivacy: onPrivacy,
                                ),
                              ],
                            ),
                          )
                        : Center(key: const ValueKey(SplashPhase.loading), child: brand),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _dot(double r, Color color) => Container(
    width: r * 2,
    height: r * 2,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
