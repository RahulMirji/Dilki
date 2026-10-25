import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/app_router.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/features/startup/startup.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// Signs out on this device and opens 01: the saved tokens and the session are cleared and
/// the launch checks run again, so 01 shows its welcome. Used by 03A (Continue with
/// Deletion) and 06.1 (Log Out).
Future<void> signOutToWelcome(BuildContext context, WidgetRef ref) async {
  final store = ref.read(secureStoreProvider);
  ref.read(sessionProvider.notifier).clear();
  // Read again by 01 once it opens, after the tokens are gone.
  ref.invalidate(startupProvider);
  await store.clearTokens();
  if (context.mounted) context.go(AppRoutes.splash);
}

/// The `GET /config` link [name] (`support`, `age_verification`), or null when the config
/// has none: the control that opens it is hidden then.
Uri? configLink(WidgetRef ref, String name) {
  final link = ref.watch(remoteConfigProvider).value?.links[name];
  return link == null ? null : Uri.tryParse(link);
}

/// Opens [uri] in the browser or the app that handles it. A link that cannot be opened
/// does nothing.
Future<void> openExternalLink(Uri uri) async {
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    // No app can open it (or the platform refused): there is nothing to show for that.
  }
}
