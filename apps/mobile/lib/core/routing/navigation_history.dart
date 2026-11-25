import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:flutter/foundation.dart';

/// Previous resolved routes, including transitions made with GoRouter.go.
class NavigationHistory extends ChangeNotifier {
  final List<Uri> _locations = [];

  void record(Uri location) {
    if (_locations.isNotEmpty && _locations.last == location) return;
    final existing = _locations.lastIndexOf(location);
    if (existing >= 0) {
      _locations.removeRange(existing + 1, _locations.length);
    } else {
      _locations.add(location);
      if (_locations.length > 100) _locations.removeAt(0);
    }
    notifyListeners();
  }

  Uri? previous(SessionInfo? session) {
    for (var i = _locations.length - 2; i >= 0; i--) {
      final location = _locations[i];
      if (sessionRedirect(session, location) == null) return location;
    }
    return null;
  }

  void clear() {
    _locations.clear();
    notifyListeners();
  }
}
