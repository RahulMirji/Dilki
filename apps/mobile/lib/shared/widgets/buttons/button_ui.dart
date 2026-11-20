import 'package:flutter/widgets.dart';

/// What a form's primary button shows. The screen decides it from its controller; the view
/// draws it with `DilkiButton` (review L-04: shared by every onboarding form).
enum ButtonUi {
  enabled,
  disabled,
  loading,

  /// Drawn like [disabled], the way the Offline frames draw the primary button, but it still
  /// acts (review M-18): `connectivity_plus` reports network interfaces, not reachability,
  /// so a false "offline" (some VPNs, some OEM builds) must not block the action. The
  /// request result decides. Draw it with [OfflineAction].
  offline,
}

/// Gives a button drawn disabled ([child], a `DilkiButton` without `onPressed`) the action
/// [onPressed], for [ButtonUi.offline]: taps and the semantics tap action both run it, and
/// screen readers announce an enabled button named [label].
class OfflineAction extends StatelessWidget {
  const OfflineAction({super.key, required this.label, required this.onPressed, required this.child});

  final String label;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onPressed, child: child),
    );
  }
}
