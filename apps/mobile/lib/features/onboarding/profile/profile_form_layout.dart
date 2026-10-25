import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';

/// The layout of the 06 frames (`s06_body()`), the pilot's `OnboardingForm` with the geometry
/// 06 draws: the TopBar under the status bar; an optional [banner] pinned 4 px under it, the form
/// then starting 4 px under the banner; the form clipped 24 px above the pinned [action], which
/// ends 16 px above the home indicator, or 16 px above the keyboard on a Cream band.
///
/// While the keyboard is open the form gets trailing space of one viewport, so a focused field
/// can be scrolled up to where the Keyboard frames show it ([scrollTargetToTop]).
class ProfileFormLayout extends StatelessWidget {
  const ProfileFormLayout({
    super.key,
    required this.topBar,
    required this.children,
    required this.action,
    required this.scrollController,
    this.banner,
  });

  final FrnduTopBar topBar;
  final Widget? banner;
  final List<Widget> children;
  final Widget action;
  final ScrollController scrollController;

  /// Space between the form and the action, and between the form and a banner.
  static const double actionGap = 24;
  static const double bannerGap = 4;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final keyboardOpen = keyboard > 0;
    final bottomGap = (keyboardOpen ? keyboard : mq.padding.bottom) + 16;
    final actionArea = Padding(padding: EdgeInsets.fromLTRB(24, actionGap, 24, bottomGap), child: action);

    return FrnduBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: mq.padding.top),
          topBar,
          if (banner != null) Padding(padding: const EdgeInsets.fromLTRB(24, bannerGap, 24, bannerGap), child: banner),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => ClipRect(
                child: SingleChildScrollView(
                  controller: scrollController,
                  physics: const ClampingScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...children,
                        if (keyboardOpen) SizedBox(height: box.maxHeight),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (keyboardOpen) ColoredBox(color: AppColors.cream, child: actionArea) else actionArea,
        ],
      ),
    );
  }
}
