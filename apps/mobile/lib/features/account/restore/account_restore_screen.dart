import 'package:flutter/widgets.dart';

import '../../system/not_built_yet_screen.dart';

/// 03A Account Restore. Placeholder until the screen is built (UI Phase 1).
class AccountRestoreScreen extends StatelessWidget {
  const AccountRestoreScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => NotBuiltYetScreen(screenId: '03A', reason: params['reason']);
}
