import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class CloudinaryImageUploader {
  const CloudinaryImageUploader();

  Future<String> upload(File image, {required String folder}) async {
    if (await image.length() > 8 * 1024 * 1024) {
      throw StateError('Choose an image smaller than 8 MB.');
    }
    const cloudName = String.fromEnvironment('CLOUDINARY_CLOUD_NAME');
    const uploadPreset = String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET');
    if (cloudName.isEmpty || uploadPreset.isEmpty) {
      throw StateError(
        'Photo uploads need CLOUDINARY_CLOUD_NAME and '
        'CLOUDINARY_UPLOAD_PRESET configured with --dart-define.',
      );
    }

    final request =
        http.MultipartRequest(
            'POST',
            Uri.https('api.cloudinary.com', '/v1_1/$cloudName/image/upload'),
          )
          ..fields['upload_preset'] = uploadPreset
          ..fields['folder'] = folder
          ..files.add(await http.MultipartFile.fromPath('file', image.path));
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = payload['error'] as Map<String, dynamic>?;
      throw StateError(error?['message'] as String? ?? 'Image upload failed.');
    }
    final url = payload['secure_url'] as String?;
    if (url == null || url.isEmpty) throw StateError('Image upload failed.');
    return url;
  }
}
