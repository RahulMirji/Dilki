import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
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

  static const double actionGap = 40;
  static const double actionHeight = 56;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    return DilkiBackground(
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  topBar,
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + (keyboard > 0 ? 0 : media.padding.bottom)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (banner != null) ...[banner!, const SizedBox(height: 32)],
                          for (final child in children)
                            Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: child),
                          const SizedBox(height: actionGap),
                          Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: action),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
