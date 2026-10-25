import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';

/// Layout of the onboarding forms (02, 03, ...): the TopBar under the status bar, a
/// scrolling body with 24 px side margins, and the bottom action area pinned 16 px above the
/// home indicator, or 16 px above the keyboard when it is open (the legal line hides then).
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

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: mq.padding.top),
        topBar,
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              controller: scrollController,
              physics: const ClampingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...children,
                    if (keyboardOpen) SizedBox(height: c.maxHeight),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24, 16, 24, bottomGap),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              action,
              if (showLegal) ...[const SizedBox(height: 14), legal!, const SizedBox(height: 2)],
            ],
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
