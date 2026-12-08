import 'dart:async';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/shared/data/preset_avatar_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Successful photos survive tab changes, within a bounded in-memory session cache.
/// Failed requests are removed immediately; refreshing a screen retries its photo providers.
class HostPhotoCache {
  HostPhotoCache(this._dio, {this.capacity = 100, DateTime Function()? now, this.accountId})
    : _now = now ?? DateTime.now;

  final Dio _dio;
  final int capacity;
  final String? accountId;
  final DateTime Function() _now;
  final _entries = <String, (DateTime, Future<ImageProvider>)>{};
  final _requests = <CancelToken>{};
  static const lifetime = Duration(minutes: 5);

  Future<ImageProvider> load(String path) {
    final entry = _entries.remove(path);
    if (entry != null && _now().difference(entry.$1) < lifetime) {
      _entries[path] = entry;
      return entry.$2;
    }
    final pending = _fetch(path);
    _entries[path] = (_now(), pending);
    while (_entries.length > capacity) {
      _entries.remove(_entries.keys.first);
    }
    // Observe failure without storing it or creating an unhandled error future.
    unawaited(
      pending.then<void>(
        (_) {},
        onError: (Object error, StackTrace stack) {
          if (identical(_entries[path]?.$2, pending)) _entries.remove(path);
        },
      ),
    );
    return pending;
  }

  Future<ImageProvider> _fetch(String path) async {
    final cancel = CancelToken();
    _requests.add(cancel);
    try {
      final response = await _dio.get<ResponseBody>(
        path,
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.stream,
          extra: {if (accountId != null) 'expectedAccountId': accountId},
        ),
      );
      final body = response.data;
      if (body == null) throw const ContractFailure('empty host photo');
      if (response.headers.value(Headers.contentTypeHeader)?.split(';').first.trim() != 'image/webp') {
        await body.stream.listen(null).cancel();
        throw const ContractFailure('host photo is not WebP');
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in body.stream) {
        if (bytes.length + chunk.length > 100000) throw const ContractFailure('host photo exceeds output limit');
        bytes.add(chunk);
      }
      if (bytes.isEmpty) throw const ContractFailure('empty host photo');
      return MemoryImage(bytes.takeBytes());
    } finally {
      _requests.remove(cancel);
    }
  }

  void clear() {
    for (final request in _requests.toList()) {
      request.cancel();
    }
    _entries.clear();
  }
}

final hostPhotoCacheProvider = Provider<HostPhotoCache>((ref) {
  // Account switches go through sign-out. Ordinary session metadata refreshes keep photos.
  final scope = ref.watch(
    sessionProvider.select((session) => (session != null, session?.status, session?.raw['account_id'])),
  );
  final cache = HostPhotoCache(ref.watch(dioProvider), accountId: scope.$3 is String ? scope.$3 as String : null);
  ref.onDispose(cache.clear);
  return cache;
});

/// API photos use the refreshing authenticated client. Tokens never reach external URLs.
final hostPhotoProvider = FutureProvider.autoDispose.family<ImageProvider, String>((ref, path) {
  ref.listen(onlineProvider, (previous, next) {
    if (previous?.value == false && next.value == true) ref.invalidateSelf();
  });
  return ref.watch(hostPhotoCacheProvider).load(path);
});

final _hostPhotoPath = RegExp(
  r'(?:^|/)hosts/([a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12})/photo$',
  caseSensitive: false,
);

ImageProvider? hostPhotoImage(WidgetRef ref, String? url) {
  if (url == null) return null;
  final preset = presetAvatarImage(url);
  if (preset != null) return preset;
  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  final match = _hostPhotoPath.firstMatch(uri.path);
  if (match != null) {
    // Rebuild only this known API route on the configured client origin. A server's media
    // origin may differ on iOS/LAN; never forward credentials to that supplied origin.
    final version = uri.queryParameters['v'];
    final path =
        '/hosts/${match[1]!.toLowerCase()}/photo${version == null ? '' : '?v=${Uri.encodeQueryComponent(version)}'}';
    return ref.watch(hostPhotoProvider(path)).asData?.value;
  }
  if (uri.path.contains('/hosts/') && uri.path.endsWith('/photo')) return null;
  return NetworkImage(url);
}
