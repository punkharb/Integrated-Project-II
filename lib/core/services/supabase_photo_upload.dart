import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../observability/log.dart';

class SupabasePhotoUpload {
  SupabasePhotoUpload({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _bucket = 'photo';

  /// Hard client-side cap per CLAUDE.md (≤2 MB per uploaded image). Pickers
  /// downscale to 1600px first; this guard rejects anything that still exceeds
  /// the limit so oversize bytes never hit the bucket.
  static const int _maxBytes = 2 * 1024 * 1024;

  void _guardSize(Uint8List bytes) {
    if (bytes.lengthInBytes > _maxBytes) {
      final mb = (bytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(1);
      Log.warn(
        'Rejected oversize image upload',
        context: {'bytes': bytes.lengthInBytes, 'maxBytes': _maxBytes},
      );
      throw Exception(
        'Image is too large ($mb MB). Maximum is 2 MB — please pick a smaller photo.',
      );
    }
  }

  Future<String> uploadPostPhoto({
    required String postId,
    required int index,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    _guardSize(bytes);
    final path = 'posts/$postId/$index.jpg';
    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    return _client.storage.from(_bucket).getPublicUrl(path);
  }

  // NOTE: bucket RLS rule needs updating to include 'photo/chats/...' path prefix.
  // MVP testing: bucket is public-write per pre-existing security debt (CLAUDE.md).
  Future<String> uploadChatImage({
    required String chatId,
    required String uid,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    _guardSize(bytes);
    final path =
        'chats/$chatId/${DateTime.now().millisecondsSinceEpoch}-$uid.jpg';
    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return _client.storage.from(_bucket).getPublicUrl(path);
  }

  Future<String> uploadPortfolioPhoto({
    required String uid,
    required String filename,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    _guardSize(bytes);
    final path = 'portfolio/$uid/$filename';
    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return _client.storage.from(_bucket).getPublicUrl(path);
  }

  Future<void> deletePortfolioPhoto({
    required String uid,
    required String filename,
  }) async {
    final path = 'portfolio/$uid/$filename';
    await _client.storage.from(_bucket).remove([path]);
  }

  Future<String> uploadTmp({
    required String uid,
    required String filename,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    final path = 'tmp/$uid/$filename';
    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    return _client.storage.from(_bucket).getPublicUrl(path);
  }

  Future<Uint8List> readFileBytes(String path) async {
    if (kIsWeb) {
      throw UnsupportedError('readFileBytes not supported on web');
    }
    return File(path).readAsBytes();
  }

  String get bucketUrl =>
      '${SupabaseConfig.url}/storage/v1/object/public/$_bucket';
}
