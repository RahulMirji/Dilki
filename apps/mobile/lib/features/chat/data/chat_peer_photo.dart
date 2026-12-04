import 'package:dilki_mobile/shared/data/host_photo_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _chatPhotoPath = RegExp(
  r'(?:^|/)chats/([a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12})/peer-photo$',
  caseSensitive: false,
);

/// Rebuild participant-photo routes on the authenticated API origin. Supplied URLs never receive credentials.
ImageProvider? chatPeerPhotoImage(WidgetRef ref, String? url) {
  if (url == null) return null;
  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  final match = _chatPhotoPath.firstMatch(uri.path);
  if (match == null) return null;
  final version = uri.queryParameters['v'];
  final path =
      '/chats/${match[1]!.toLowerCase()}/peer-photo'
      '${version == null ? '' : '?v=${Uri.encodeQueryComponent(version)}'}';
  return ref.watch(hostPhotoProvider(path)).asData?.value;
}
