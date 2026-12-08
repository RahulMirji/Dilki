import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/shared/data/preset_avatar_image.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _privateAvatarImageProvider = FutureProvider.autoDispose.family<ImageProvider, String>((ref, id) async {
  ref.watch(sessionProvider.select((session) => (session != null, session?.status)));
  ref.listen(onlineProvider, (previous, next) {
    if (previous?.value == false && next.value == true) ref.invalidateSelf();
  });
  final bytes = await ref.watch(uploadsApiProvider).avatarBytes(id);
  return MemoryImage(bytes);
});

/// Known public presets use the bundled catalogue. Personal images use refreshing API authentication.
ImageProvider? accountAvatarImage(WidgetRef ref, String? url) {
  if (url == null) return null;
  final preset = presetAvatarImage(url);
  if (preset != null) return preset;
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.path.endsWith('/image') || !uri.path.contains('/uploads/')) return NetworkImage(url);
  // The server may advertise its loopback/LAN origin. Rebuild only the known avatar
  // route on the authenticated client; credentials never reach the supplied origin.
  final match = RegExp(r'(?:^|/)uploads/([a-fA-F0-9-]{36})/image$').firstMatch(uri.path);
  if (match == null) return null;
  final id = match[1]!.toLowerCase();
  if (!RegExp(r'^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$').hasMatch(id)) return null;
  return ref.watch(_privateAvatarImageProvider(id)).value;
}
