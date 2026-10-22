import 'package:flutter/widgets.dart';

import '../system/not_built_yet_screen.dart';

/// 68 Legal Viewer. Placeholder until the screen is built (UI Phase 1).
class LegalViewerScreen extends StatelessWidget {
  const LegalViewerScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => NotBuiltYetScreen(screenId: '68', reason: params['reason']);
}
