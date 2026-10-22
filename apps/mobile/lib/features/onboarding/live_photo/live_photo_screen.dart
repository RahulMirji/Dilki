import 'package:flutter/widgets.dart';

import '../../system/not_built_yet_screen.dart';

/// 06A Live Photo. Placeholder until the screen is built (UI Phase 1).
class LivePhotoScreen extends StatelessWidget {
  const LivePhotoScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => NotBuiltYetScreen(screenId: '06A', reason: params['reason']);
}
