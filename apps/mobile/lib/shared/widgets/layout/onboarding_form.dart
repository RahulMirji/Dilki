import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/layout/under_action_area.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';

/// Layout of the onboarding forms (02, 03, ...): the TopBar under the status bar, a
/// scrolling body with 24 px side margins that runs under the bottom action area, and the
/// action area pinned 16 px above the home indicator, or 16 px above the keyboard when it is
/// open (the legal line hides then).
///
/// While the keyboard is open the body gets trailing space of one viewport, so a focused
/// field can be scrolled up to where the Keyboard-Open frames show it.
class OnboardingForm extends StatelessWidget {
  const OnboardingForm({
    super.key,
    required this.topBar,
    required this.children,
    required this.action,
    this.legal,
    this.scrollController,
    this.overlay,
  });

  final FrnduTopBar topBar;
  final List<Widget> children;
  final Widget action;
  final Widget? legal;
  final ScrollController? scrollController;

  /// Painted over the form, positioned with [actionTop] (for toasts).
  final Widget Function(double actionTop)? overlay;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final keyboardOpen = keyboard > 0;
    final bottomGap = (keyboardOpen ? keyboard : mq.padding.bottom) + 16;
    final showLegal = legal != null && !keyboardOpen;
    final actionHeight = 56 + (showLegal ? 14 + 18 + 2 : 0);

    final actions = Padding(
      padding: EdgeInsets.fromLTRB(24, 16, 24, bottomGap),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          action,
          if (showLegal) ...[const SizedBox(height: 14), legal!, const SizedBox(height: 2)],
        ],
      ),
    );
    // The body runs to the bottom edge behind the (transparent) action area, so it is not cut
    // off above the button; its end padding lets the last field scroll up to where the column
    // layout ended it (16 px above the button).
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: mq.padding.top),
        topBar,
        Expanded(
          child: UnderActionArea(
            gap: 0,
            actions: actions,
            builder: (context, endPadding) => LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                controller: scrollController,
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(24, 0, 24, endPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...children,
                    if (keyboardOpen) SizedBox(height: c.maxHeight - endPadding),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );

    return FrnduBackground(
      child: overlay == null
          ? form
          : Stack(fit: StackFit.expand, children: [form, overlay!(mq.size.height - bottomGap - actionHeight)]),
    );
  }
}
