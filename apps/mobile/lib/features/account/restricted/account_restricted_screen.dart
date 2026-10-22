import 'package:flutter/widgets.dart';

import '../../system/not_built_yet_screen.dart';

/// 56 Account Restricted. Placeholder until the screen is built (UI Phase 1).
class AccountRestrictedScreen extends StatelessWidget {
  const AccountRestrictedScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => NotBuiltYetScreen(screenId: '56', reason: params['reason']);
}
