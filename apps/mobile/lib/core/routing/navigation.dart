import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/routing/app_router.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';
import 'package:frndu_mobile/features/startup/startup.dart';
import 'package:go_router/go_router.dart';

/// Navigation by design screen ID (the IDs of `flow.js` and the design README).
extension FrnduNavigation on BuildContext {
  /// Replaces the stack with screen [id]. [params] reach the screen's builder (for example
  /// `reason` for 64 and 68).
  void goScreen(String id, {Map<String, String>? params}) => go(AppRoutes.screen(id, params: params));

  /// Pushes screen [id] over the current one.
  Future<T?> pushScreen<T extends Object?>(String id, {Map<String, String>? params}) =>
      push<T>(AppRoutes.screen(id, params: params));
}

/// After the server answered with a new account state: remember it, then open the screen
/// it belongs on (account gates first, then the open onboarding step, then home by role).
void goToSession(BuildContext context, WidgetRef ref, SessionInfo session) {
  ref.read(sessionProvider.notifier).set(session);
  context.goScreen(screenForSession(session));
}
