import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _privateAvatarImageProvider = FutureProvider.autoDispose.family<ImageProvider, String>((ref, id) async {
  final bytes = await ref.watch(uploadsApiProvider).avatarBytes(id);
  return MemoryImage(bytes);
});

/// Public presets use their shared CDN URL. Personal images use refreshing API authentication.
ImageProvider? accountAvatarImage(WidgetRef ref, String? url) {
  if (url == null) return null;
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.path.endsWith('/image') || !uri.path.contains('/uploads/')) return NetworkImage(url);
  final api = Uri.parse(ref.read(dioProvider).options.baseUrl);
  final prefix = '${api.path.replaceFirst(RegExp(r'/$'), '')}/uploads/';
  if (uri.hasAuthority &&
      api.hasAuthority &&
      uri.origin == api.origin &&
      uri.path.startsWith(prefix) &&
      uri.path.endsWith('/image')) {
    final id = uri.path.substring(prefix.length, uri.path.length - '/image'.length);
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) return null;
    return ref.watch(_privateAvatarImageProvider(id)).value;
  }
  return NetworkImage(url);
}
