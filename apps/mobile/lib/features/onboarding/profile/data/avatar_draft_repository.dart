import 'dart:convert';

import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dilki_mobile/shared/widgets/media/crop_view.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedAvatarDraft {
  const SavedAvatarDraft({required this.preview, this.uploadId, this.presetId});
  final Uint8List preview;
  final String? uploadId;
  final String? presetId;
}

/// Stores only avatar identifiers, scoped to the server-confirmed account ID.
/// An upload is re-authorized through its owner-only status endpoint before restoration.
class AvatarDraftRepository {
  AvatarDraftRepository(this._uploads, {SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  final UploadsApi _uploads;
  final SharedPreferencesAsync _preferences;
  String _key(String userId) => 'dilki.profile.avatar.v1.$userId';

  Future<void> save(String userId, {String? uploadId, String? presetId}) =>
      _preferences.setString(_key(userId), jsonEncode({'upload_id': uploadId, 'preset_id': presetId}));
  Future<void> clear(String userId) => _preferences.remove(_key(userId));

  Future<SavedAvatarDraft?> restore(String userId) async {
    final stored = await _preferences.getString(_key(userId));
    if (stored == null) return null;
    final data = jsonDecode(stored) as Map<String, dynamic>;
    final presetId = data['preset_id'] as String?;
    if (presetId != null) {
      final preset = AvatarPalette.presets.where((entry) => entry.id == presetId).firstOrNull;
      if (preset == null) return null;
      final bytes = await rootBundle.load(preset.assetPath);
      return SavedAvatarDraft(
        preview: bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        presetId: presetId,
      );
    }
    final uploadId = data['upload_id'] as String?;
    if (uploadId == null) return null;
    final status = await _uploads.status(uploadId);
    if (status.state != UploadState.ready || status.url == null) return null;
    // The endpoint is derived from the ID, never a server-supplied URL carrying a bearer token.
    final bytes = await _uploads.avatarBytes(uploadId);
    final preview = await reencodeJpeg(bytes, maxDimension: 512, maxBytes: 100000);
    return SavedAvatarDraft(preview: preview, uploadId: uploadId);
  }
}

final avatarDraftRepositoryProvider = Provider<AvatarDraftRepository>(
  (ref) => AvatarDraftRepository(ref.watch(uploadsApiProvider)),
);
