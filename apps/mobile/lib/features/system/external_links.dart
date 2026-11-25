import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// The store listing of this platform from `GET /config` links (`store_ios` on iOS,
/// `store_android` otherwise); null hides the controls that open it.
String? storeLink(RemoteConfig? config) =>
    config?.links[defaultTargetPlatform == TargetPlatform.iOS ? 'store_ios' : 'store_android'];

/// Opens [link] (from `GET /config`) outside the app: browser, store or mail app.
Future<void> openExternalLink(String link) async {
  final uri = Uri.tryParse(link);
  if (uri == null || !isAllowedExternalLink(uri)) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    // No app can open the link; the screen stays as it is.
  }
}

/// Only browser, store and support links supplied by config may leave the app.
bool isAllowedExternalLink(Uri uri) => switch (uri.scheme.toLowerCase()) {
  'https' => uri.host.isNotEmpty && uri.userInfo.isEmpty,
  'mailto' => uri.path.isNotEmpty && !uri.path.contains('\n') && !uri.path.contains('\r'),
  'market' => uri.host == 'details' && uri.queryParameters['id']?.isNotEmpty == true,
  'itms-apps' => uri.host == 'apps.apple.com' && uri.userInfo.isEmpty,
  _ => false,
};
