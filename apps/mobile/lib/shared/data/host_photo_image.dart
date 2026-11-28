import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// API photos use the refreshing authenticated client. Tokens never reach external URLs.
final hostPhotoProvider = FutureProvider.autoDispose.family<ImageProvider, String>((ref, path) async {
  ref.watch(sessionProvider);
  final response = await ref
      .watch(dioProvider)
      .get<List<int>>(path, options: Options(responseType: ResponseType.bytes));
  final bytes = response.data;
  if (response.headers.value(Headers.contentTypeHeader)?.split(';').first.trim() != 'image/webp' ||
      bytes == null ||
      bytes.isEmpty ||
      bytes.length > 100000) {
    throw const ContractFailure('invalid host photo');
  }
  return MemoryImage(Uint8List.fromList(bytes));
});

ImageProvider? hostPhotoImage(WidgetRef ref, String? url) {
  if (url == null) return null;
  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  final api = Uri.parse(ref.read(dioProvider).options.baseUrl);
  final prefix = '${api.path.replaceFirst(RegExp(r'/$'), '')}/hosts/';
  if (uri.hasAuthority && uri.origin == api.origin && uri.path.startsWith(prefix)) {
    final suffix = uri.path.substring(prefix.length);
    if (RegExp(r'^[a-fA-F0-9-]{36}/photo$').hasMatch(suffix)) {
      return ref.watch(hostPhotoProvider('/hosts/$suffix${uri.hasQuery ? '?${uri.query}' : ''}')).asData?.value;
    }
  }
  return NetworkImage(url);
}
