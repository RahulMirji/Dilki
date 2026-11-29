import 'dart:math' as math;

import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/layout/app_viewport.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/widgets.dart';

/// A scrollable form with its primary action directly after the fields.
/// Fields, validation and actions share one scroll view, including with the keyboard open.
class OnboardingForm extends StatelessWidget {
  const OnboardingForm({
    super.key,
    required this.topBar,
    required this.children,
    required this.action,
    this.afterAction = const [],
    this.legal,
    this.scrollController,
  });

  final DilkiTopBar topBar;
  final List<Widget> children;
  final Widget action;
  final List<Widget> afterAction;
  final Widget? legal;
  final ScrollController? scrollController;
  static const actionGap = 16.0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // Keep related fields/actions together; balance additional tall-window space.
    final extraTop = mq.viewInsets.bottom > 0
        ? 0.0
        : math.min(56.0, math.max(0.0, mq.size.height - AppViewport.referenceSize.height) / 3);
    return DilkiBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: mq.padding.top),
          topBar,
          Expanded(
            child: SingleChildScrollView(
              controller: scrollController,
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                24,
                extraTop,
                24,
                (mq.viewInsets.bottom > 0 ? mq.viewInsets.bottom : mq.padding.bottom) + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...children,
                  const SizedBox(height: actionGap),
                  action,
                  for (final child in afterAction) ...[const SizedBox(height: 12), child],
                  if (legal != null) ...[const SizedBox(height: 12), legal!],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
