import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';
import 'package:url_launcher/url_launcher.dart';

/// The store listing of this platform from `GET /config` links (`store_ios` on iOS,
/// `store_android` otherwise); null hides the controls that open it.
String? storeLink(RemoteConfig? config) =>
    config?.links[defaultTargetPlatform == TargetPlatform.iOS ? 'store_ios' : 'store_android'];

/// Opens [link] (from `GET /config`) outside the app: browser, store or mail app.
Future<void> openExternalLink(String link) async {
  final uri = Uri.tryParse(link);
  if (uri == null) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    // No app can open the link; the screen stays as it is.
  }
}
