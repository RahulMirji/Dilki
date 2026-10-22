import 'package:flutter/widgets.dart';

import '../../system/not_built_yet_screen.dart';

/// 05 Role Select. Placeholder until the screen is built (UI Phase 1).
class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => NotBuiltYetScreen(screenId: '05', reason: params['reason']);
}
