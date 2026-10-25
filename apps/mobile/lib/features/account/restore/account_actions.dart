import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/features/auth/data/auth_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// Signs out and opens 01: the tokens and the session are cleared (and revoked on the
/// server, see [signOutProvider]); the launch checks run again, so 01 shows its welcome.
/// Used by 03A (Continue with Deletion) and 06.1 (Log Out).
Future<void> signOutToWelcome(BuildContext context, WidgetRef ref) async {
  await ref.read(signOutProvider)();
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
