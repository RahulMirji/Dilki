import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';

import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/widgets.dart';

/// The layout of the 06 frames (`s06_body()`), the pilot's `OnboardingForm` with the geometry
/// 06 draws: the TopBar under the status bar; an optional [banner] pinned 4 px under it, the form
/// then starting 4 px under the banner; the pinned [action] (one 56 px button) ends 16 px above
/// the home indicator, or 16 px above the keyboard.
///
/// The form runs to the bottom of the screen behind the action, which paints nothing behind
/// itself; the form ends with the action's height plus 24 px of room, so its end scrolls above
/// the action. While the keyboard is open the form gets trailing space of one viewport, so a
/// focused field can be scrolled up to where the Keyboard frames show it ([scrollTargetToTop]).
class ProfileFormLayout extends StatelessWidget {
  const ProfileFormLayout({
    super.key,
    required this.topBar,
    required this.children,
    required this.action,
    required this.scrollController,
    this.banner,
  });

  final DilkiTopBar topBar;
  final Widget? banner;
  final List<Widget> children;
  final Widget action;
  final ScrollController scrollController;

  /// Space between the form and the action, and between the form and a banner.
  static const double actionGap = 24;
  static const double bannerGap = 4;

  /// Height of [action]: one button.
  static const double actionHeight = 56;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final keyboardOpen = keyboard > 0;
    final bottomGap = (keyboardOpen ? keyboard : mq.padding.bottom) + 16;
    final actionArea = Padding(padding: EdgeInsets.fromLTRB(24, 0, 24, bottomGap), child: action);
    final endRoom = actionGap + actionHeight + bottomGap;

    return DilkiBackground(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: mq.padding.top),
              topBar,
              if (banner != null)
                Padding(padding: const EdgeInsets.fromLTRB(24, bannerGap, 24, bannerGap), child: banner),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => ClipRect(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(24, 0, 24, endRoom),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...children,
                          if (keyboardOpen) SizedBox(height: box.maxHeight - endRoom),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: actionArea),
        ],
      ),
    );
  }
}
