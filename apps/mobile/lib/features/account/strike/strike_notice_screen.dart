import 'package:flutter/widgets.dart';

import '../../system/not_built_yet_screen.dart';

/// 57 Strike Notice. Placeholder until the screen is built (UI Phase 1).
class StrikeNoticeScreen extends StatelessWidget {
  const StrikeNoticeScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => NotBuiltYetScreen(screenId: '57', reason: params['reason']);
}
