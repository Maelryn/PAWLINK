import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_config.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';

/// A photo the API now holds, with the probe the trust pipeline needs.
class UploadedPhoto {
  const UploadedPhoto({required this.url, required this.probeId});

  final String url;
  final String probeId;
}

/// Sends one local photo to `POST /uploads/photo`.
///
/// The backend stores the bytes under `apps/Photos`, reads EXIF + dHash before
/// writing, and answers the URL to put in `POST /cases`.
class PhotoUploader {
  PhotoUploader(this._client);

  final ApiClient _client;

  Future<UploadedPhoto> upload(String path) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        path,
        filename: path.split('/').last,
      ),
    });

    final json = await _client.postForm('/uploads/photo', form);
    final url = json['url'];
    final probeId = json['probeId'];
    if (url is! String || probeId is! String) {
      throw const ApiException(
        status: 0,
        code: 'BAD_RESPONSE',
        message: "Réponse d'envoi de photo invalide.",
      );
    }
    return UploadedPhoto(url: url, probeId: probeId);
  }
}

/// Null in demo mode: the report then keeps the local photo path, as before.
final photoUploaderProvider = Provider<PhotoUploader?>((ref) {
  if (!ApiConfig.on(ApiFeature.uploads)) return null;
  return PhotoUploader(ref.watch(apiClientProvider));
});
