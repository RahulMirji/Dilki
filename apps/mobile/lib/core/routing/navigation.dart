import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/shared/widgets/navigation/back_scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Navigation by design screen ID (the IDs of `flow.js` and the design README).
extension DilkiNavigation on BuildContext {
  /// Uses the page's previous permitted route, with a destination for direct links.
  void backOrScreen(String id) {
    final scope = PageBackScope.maybeOf(this);
    if (scope != null) {
      scope.navigateBack(id);
    } else if (canPop()) {
      pop();
    } else {
      goScreen(id);
    }
  }

  void backToPrevious() {
    final scope = PageBackScope.maybeOf(this);
    if (scope != null) {
      scope.onBack?.call();
    } else if (canPop()) {
      pop();
    } else {
      go(AppRoutes.splash);
    }
  }

  /// Replaces the stack with screen [id]. [params] reach the screen's builder (for example
  /// `reason` for 64 and 68).
  void goScreen(String id, {Map<String, String>? params}) => go(AppRoutes.screen(id, params: params));

  /// Pushes screen [id] over the current one.
  Future<T?> pushScreen<T extends Object?>(String id, {Map<String, String>? params}) =>
      push<T>(AppRoutes.screen(id, params: params));
}

/// After the server answered with a new account state: remember it, then open the screen
/// it belongs on (account gates first, then the open onboarding step, then home by role).
/// The router guard enforces the same rule ([sessionRedirect]); this only avoids waiting for it.
void goToSession(BuildContext context, WidgetRef ref, SessionInfo session) {
  ref.read(sessionProvider.notifier).set(session);
  context.goScreen(screenForSession(session));
}
