import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The Theme row of 40 and its sheet. There is no dark palette yet (open decision D5), so the
/// row is behind the `theme_picker` feature flag of `GET /config` and the choice is only stored.
enum ThemeChoice {
  system('system'),
  light('light'),
  dark('dark');

  const ThemeChoice(this.stored);

  final String stored;

  /// The feature flag of `GET /config` (`features.theme_picker`) that shows the Theme row.
  static const featureFlag = 'theme_picker';
}

/// Where a [ThemeChoice] is kept on the device.
abstract interface class ThemeChoiceStore {
  Future<String?> read();
  Future<void> write(String value);
}

class PrefsThemeChoiceStore implements ThemeChoiceStore {
  static const key = 'frndu.theme';

  @override
  Future<String?> read() => SharedPreferencesAsync().getString(key);

  @override
  Future<void> write(String value) => SharedPreferencesAsync().setString(key, value);
}

final themeChoiceStoreProvider = Provider<ThemeChoiceStore>((ref) => PrefsThemeChoiceStore());

/// The saved theme choice; [ThemeChoice.system] until one is saved or while it loads.
class ThemeChoiceController extends Notifier<ThemeChoice> {
  /// Set once the person picks, so a slow read does not overwrite the new choice.
  bool _picked = false;

  @override
  ThemeChoice build() {
    unawaited(_restore());
    return ThemeChoice.system;
  }

  Future<void> _restore() async {
    final String? stored;
    try {
      stored = await ref.read(themeChoiceStoreProvider).read();
    } on Exception {
      // Storage errors count as nothing saved.
      return;
    }
    if (!ref.mounted || _picked) return;
    for (final c in ThemeChoice.values) {
      if (c.stored == stored) state = c;
    }
  }

  Future<void> set(ThemeChoice choice) async {
    _picked = true;
    state = choice;
    try {
      await ref.read(themeChoiceStoreProvider).write(choice.stored);
    } on Exception {
      // The choice still applies for this run.
    }
  }
}

final themeChoiceProvider = NotifierProvider<ThemeChoiceController, ThemeChoice>(ThemeChoiceController.new);
