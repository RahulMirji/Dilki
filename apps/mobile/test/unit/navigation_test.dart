import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/app/screen_registry.dart';
import 'package:frndu_mobile/core/routing/screens.dart';

/// UI Phase 4 exit check (`docs/planning/ui_implementation_phases.md` §6.4): every screen of the design set
/// is built, and no link in the app leads to a screen that is not.
void main() {
  test('every design screen has a builder or its own route', () {
    final missing = [
      for (final id in ScreenIds.all)
        if (!screenBuilders.containsKey(id) && !nonRouteScreens.contains(id)) id,
    ];
    expect(missing, isEmpty, reason: 'screens without a builder: $missing');
  });

  test('the registry holds only design screens', () {
    expect(screenBuilders.keys.where((id) => !ScreenIds.all.contains(id)), isEmpty);
    expect(nonRouteScreens.where((id) => !ScreenIds.all.contains(id)), isEmpty);
  });

  test('every literal screen link in lib/ opens a built screen', () {
    final call = RegExp(r"""(?:goScreen|pushScreen|AppRoutes\.screen)\(\s*'([^']+)'""");
    final broken = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      for (final m in call.allMatches(file.readAsStringSync())) {
        if (!screenBuilders.containsKey(m.group(1))) broken.add('${file.path}: ${m.group(1)}');
      }
    }
    expect(broken, isEmpty, reason: 'links to unregistered screens: $broken');
  });

  test('the development stub is gone', () {
    expect(File('lib/features/system/not_built_yet_screen.dart').existsSync(), isFalse);
    final mentions = [
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart') && file.readAsStringSync().contains('NotBuiltYet')) file.path,
    ];
    expect(mentions, isEmpty);
  });
}
