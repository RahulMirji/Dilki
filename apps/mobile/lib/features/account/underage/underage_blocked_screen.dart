import 'package:flutter/widgets.dart';

import '../../system/not_built_yet_screen.dart';

/// 06.1 Under-18 Blocked. Placeholder until the screen is built (UI Phase 1).
class UnderageBlockedScreen extends StatelessWidget {
  const UnderageBlockedScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => NotBuiltYetScreen(screenId: '06.1', reason: params['reason']);
}
