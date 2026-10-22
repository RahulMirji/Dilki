import 'package:flutter/widgets.dart';

import '../../system/not_built_yet_screen.dart';

/// 04 Gender. Placeholder until the screen is built (UI Phase 1).
class GenderScreen extends StatelessWidget {
  const GenderScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => NotBuiltYetScreen(screenId: '04', reason: params['reason']);
}
