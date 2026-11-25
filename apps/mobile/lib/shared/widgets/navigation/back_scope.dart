import 'package:flutter/widgets.dart';

/// Registers existing page back controls so a page receives exactly one back header.
class PageBackControls extends ChangeNotifier {
  final Set<Object> _controls = {};
  bool _scheduled = false;
  bool _disposed = false;
  bool get hasControl => _controls.isNotEmpty;

  void register(Object control) {
    _controls.add(control);
    _changed();
  }

  void unregister(Object control) {
    _controls.remove(control);
    _changed();
  }

  void _changed() {
    if (_scheduled || _disposed) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class PageBackScope extends InheritedWidget {
  const PageBackScope({
    super.key,
    required this.controls,
    required this.onBack,
    required this.navigateBack,
    required super.child,
  });
  final PageBackControls controls;
  final VoidCallback? onBack;
  final void Function(String? fallback) navigateBack;

  static PageBackScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PageBackScope>();

  @override
  bool updateShouldNotify(PageBackScope oldWidget) => controls != oldWidget.controls || onBack != oldWidget.onBack;
}

class PageBackControl extends StatefulWidget {
  const PageBackControl({super.key, required this.child});
  final Widget child;
  @override
  State<PageBackControl> createState() => _PageBackControlState();
}

class _PageBackControlState extends State<PageBackControl> {
  PageBackControls? _controls;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = PageBackScope.maybeOf(context)?.controls;
    if (_controls == next) return;
    _controls?.unregister(this);
    _controls = next;
    next?.register(this);
  }

  @override
  void dispose() {
    _controls?.unregister(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
