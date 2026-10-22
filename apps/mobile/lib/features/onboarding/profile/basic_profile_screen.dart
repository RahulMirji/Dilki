import 'package:flutter/widgets.dart';

import '../../system/not_built_yet_screen.dart';

/// 06 Basic Profile. Placeholder until the screen is built (UI Phase 1).
class BasicProfileScreen extends StatelessWidget {
  const BasicProfileScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => NotBuiltYetScreen(screenId: '06', reason: params['reason']);
}
