import 'package:flutter/widgets.dart';

import '../../system/not_built_yet_screen.dart';

/// 12 Permissions Primer. Placeholder until the screen is built (UI Phase 1).
class PermissionsPrimerScreen extends StatelessWidget {
  const PermissionsPrimerScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => NotBuiltYetScreen(screenId: '12', reason: params['reason']);
}
