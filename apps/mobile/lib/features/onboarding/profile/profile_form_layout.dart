import 'package:dilki_mobile/shared/widgets/layout/onboarding_form.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/widgets.dart';

/// Profile fields and Save share the same scrollable form.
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

  static const double actionGap = 16;
  static const double bannerGap = 4;
  static const double actionHeight = 56;

  @override
  Widget build(BuildContext context) => OnboardingForm(
    topBar: topBar,
    scrollController: scrollController,
    action: action,
    children: [
      if (banner != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: bannerGap),
          child: banner,
        ),
      ...children,
    ],
  );
}
