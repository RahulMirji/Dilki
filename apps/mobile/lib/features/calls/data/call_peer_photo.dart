import 'package:dilki_mobile/shared/data/host_photo_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _peerPhotoPath = RegExp(
  r'(?:^|/)calls/([a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12})/peer-photo$',
  caseSensitive: false,
);

/// Participant photos use the authenticated, refreshing API client. The route is rebuilt
/// on that client's origin so bearer credentials never follow a supplied external URL.
ImageProvider? callPeerPhotoImage(WidgetRef ref, String? url) {
  if (url == null) return null;
  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  final match = _peerPhotoPath.firstMatch(uri.path);
  if (match != null) {
    final version = uri.queryParameters['v'];
    final path =
        '/calls/${match[1]!.toLowerCase()}/peer-photo${version == null ? '' : '?v=${Uri.encodeQueryComponent(version)}'}';
    return ref.watch(hostPhotoProvider(path)).asData?.value;
  }
  return hostPhotoImage(ref, url);
}
