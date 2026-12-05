import 'package:flutter/widgets.dart';

/// Builds a screen from the query parameters of its route (`/screen/<id>?reason=...`).
typedef ScreenBuilder = Widget Function(Map<String, String> params);

/// The app's route paths. Screens of the design set are reached by design ID
/// (`/screen/04`, `/screen/64?reason=Maintenance`); 01, 02 and 03 have their own paths.
abstract final class AppRoutes {
  static const splash = '/';
  static const phone = '/phone';
  static const otp = '/otp';

  static const _screenPrefix = '/screen/';

  /// Screen [id] of the design set. [reason] names the frame state a screen opens in (64, 68);
  /// [params] are more query parameters for the screen's builder.
  static String screen(String id, {String? reason, Map<String, String>? params}) {
    final query = {...?params, 'reason': ?reason};
    return Uri(path: '$_screenPrefix$id', queryParameters: query.isEmpty ? null : query).toString();
  }

  /// The design ID of a `/screen/<id>` location, null for every other path.
  static String? screenIdOf(Uri location) {
    final path = location.path;
    if (!path.startsWith(_screenPrefix)) return null;
    final id = path.substring(_screenPrefix.length);
    return id.isEmpty ? null : id;
  }
}
