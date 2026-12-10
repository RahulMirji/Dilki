import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/login_art.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/language_pill.dart';
import 'package:dilki_mobile/shared/widgets/navigation/back_scope.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/widgets.dart';

/// Phone entry and OTP verification share the illustration, panel and action coordinates.
class AuthEntryLayout extends StatelessWidget {
  const AuthEntryLayout({
    super.key,
    required this.fields,
    required this.action,
    required this.focusNode,
    required this.onBack,
    this.afterAction,
    this.showBack = true,
    this.onLanguage,
    this.scrollController,
  });

  final Widget fields;
  final Widget action;
  final Widget? afterAction;
  final FocusNode focusNode;
  final VoidCallback onBack;
  final bool showBack;
  final VoidCallback? onLanguage;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final editing = keyboard > 0;
    return PageBackControl(
      child: GestureDetector(
        onTap: focusNode.unfocus,
        child: ColoredBox(
          color: AppColors.loginLavender,
          child: Padding(
            // The non-resizing Scaffold leaves the IME inset for this layout to consume once.
            padding: EdgeInsets.only(bottom: editing ? keyboard : media.padding.bottom),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final closedHeight = math.min(350.0, media.size.height * 0.40);
                // Retain artwork while reserving the intact form and fixed action.
                // Extra error/offline copy scrolls instead of displacing the action.
                double textHeight(String text, FStyle style) {
                  final painter = TextPainter(
                    text: TextSpan(
                      text: text,
                      style: style.textStyle(text: text),
                    ),
                    strutStyle: style.strut,
                    textDirection: Directionality.of(context),
                    textScaler: media.textScaler,
                    locale: Localizations.maybeLocaleOf(context),
                  )..layout(maxWidth: math.max(1.0, bounds.maxWidth - 48));
                  final height = painter.height;
                  painter.dispose();
                  return height;
                }

                final essentialHeight = 12 + textHeight(l.phoneFieldLabel, AppText.label) + 8 + 56 + 16 + 56 + 5;
                final fieldsHeight =
                    textHeight(l.phoneTitle, AppText.display) +
                    12 +
                    textHeight(l.phoneDescription, AppText.body) +
                    12 +
                    textHeight(l.phoneFieldLabel, AppText.label) +
                    8 +
                    56;
                final formHeight = 12 + fieldsHeight + 16 + 56 + 5;
                final compactMaximum = math.min(closedHeight * 0.65, math.max(0.0, bounds.maxHeight - essentialHeight));
                final compactMinimum = math.min(media.padding.top, compactMaximum);
                final headerHeight = editing
                    ? (bounds.maxHeight - formHeight).clamp(compactMinimum, compactMaximum).toDouble()
                    : math.min(closedHeight, math.max(0.0, bounds.maxHeight - 180));
                final content = ConstrainedBox(
                  constraints: BoxConstraints(minHeight: fieldsHeight),
                  child: fields,
                );
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      key: const ValueKey('phone-login-art'),
                      top: 0,
                      left: 0,
                      right: 0,
                      // The square image continues behind the form's rounded top corners.
                      height: headerHeight + 32,
                      child: _AuthEntryHeader(
                        compact: editing,
                        showBack: showBack,
                        onBack: onBack,
                        onLanguage: onLanguage,
                      ),
                    ),
                    Positioned(
                      top: headerHeight,
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: ClipRRect(
                        key: const ValueKey('phone-login-panel'),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                        child: ColoredBox(
                          color: AppColors.loginLavender,
                          child: editing
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: SingleChildScrollView(
                                        controller: scrollController,
                                        physics: const ClampingScrollPhysics(),
                                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                                        child: content,
                                      ),
                                    ),
                                    // A real 5 logical-pixel gap, including during IME metric changes.
                                    Padding(padding: const EdgeInsets.fromLTRB(24, 16, 24, 5), child: action),
                                  ],
                                )
                              : SingleChildScrollView(
                                  physics: const ClampingScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      SizedBox(
                                        height: fieldsHeight,
                                        child: SingleChildScrollView(
                                          controller: scrollController,
                                          physics: const ClampingScrollPhysics(),
                                          child: content,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      action,
                                      if (afterAction != null) ...[const SizedBox(height: 12), afterAction!],
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// One square full-bleed image canvas, including behind the status bar and form panel.
class _AuthEntryHeader extends StatelessWidget {
  const _AuthEntryHeader({
    required this.compact,
    required this.showBack,
    required this.onBack,
    required this.onLanguage,
  });
  final bool compact;
  final bool showBack;
  final VoidCallback onBack;
  final VoidCallback? onLanguage;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return ClipRect(
      key: const ValueKey('phone-login-image-clip'),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [AppColors.blueTint, AppColors.blueTint, AppColors.coralTint],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final controlsFit = bounds.maxHeight >= top + 100;
            return Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: math.min(top + (controlsFit && !compact ? 48 : 0), bounds.maxHeight)),
                  child: ExcludeSemantics(
                    child: Image.asset(LoginArt.hero, fit: BoxFit.contain, alignment: Alignment.bottomCenter),
                  ),
                ),
                if (controlsFit)
                  Positioned(
                    top: top,
                    left: 12,
                    right: 12,
                    child: Row(
                      children: [
                        if (showBack) TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
                        const Spacer(),
                        if (onLanguage != null)
                          LanguagePill(
                            label: l.languageNativeName,
                            semanticLabel: l.languageSheetTitle,
                            onTap: onLanguage!,
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
