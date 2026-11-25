import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/back_scope.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/material.dart';

/// Reuses a page's back control, adding a safe-area header when it has none.
class PageBackFrame extends StatefulWidget {
  const PageBackFrame({
    super.key,
    required this.child,
    required this.onBack,
    required this.navigateBack,
    required this.navigation,
  });
  final Widget child;
  final VoidCallback? Function() onBack;
  final Listenable navigation;
  final void Function(String? fallback) navigateBack;

  @override
  State<PageBackFrame> createState() => _PageBackFrameState();
}

class _PageBackFrameState extends State<PageBackFrame> {
  final _controls = PageBackControls();
  final _pageKey = GlobalKey();
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _checked = true);
    });
  }

  @override
  void dispose() {
    _controls.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_controls, widget.navigation]),
    builder: (context, _) {
      final back = widget.onBack();
      final addHeader = _checked && !_controls.hasControl && back != null;
      final page = KeyedSubtree(
        key: _pageKey,
        child: PageBackScope(controls: _controls, onBack: back, navigateBack: widget.navigateBack, child: widget.child),
      );
      if (!addHeader) return page;
      return DilkiBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(
              bottom: false,
              child: DilkiTopBar(
                leading: TopBarButton(
                  glyph: LucideGlyph.arrowLeft,
                  onTap: back,
                  semanticLabel: AppLocalizations.of(context).back,
                ),
              ),
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: Theme(
                  data: Theme.of(context).copyWith(scaffoldBackgroundColor: Colors.transparent),
                  child: page,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
