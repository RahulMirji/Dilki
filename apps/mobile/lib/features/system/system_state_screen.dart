import 'package:flutter/widgets.dart';

import 'not_built_yet_screen.dart';

/// 64 System States. Placeholder until the screen is built (UI Phase 1).
class SystemStateScreen extends StatelessWidget {
  const SystemStateScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => NotBuiltYetScreen(screenId: '64', reason: params['reason']);
}
