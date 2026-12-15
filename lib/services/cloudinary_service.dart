import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class CloudinaryService {
  CloudinaryService({
    required String cloudName,
    required String uploadPreset,
    http.Client? client,
  })  : _cloudName = cloudName.trim(),
        _uploadPreset = uploadPreset.trim(),
        _client = client ?? http.Client();

  static const cloudName = String.fromEnvironment('CLOUDINARY_CLOUD_NAME');
  static const uploadPreset =
      String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET');

  final String _cloudName;
  final String _uploadPreset;
  final http.Client _client;

  bool get isConfigured => _cloudName.isNotEmpty && _uploadPreset.isNotEmpty;

  Future<String> uploadImage(
    Uint8List bytes, {
    required String contentType,
  }) async {
    if (!isConfigured) {
      throw StateError(
        'Cloudinary is not configured. Build with CLOUDINARY_CLOUD_NAME and '
        'CLOUDINARY_UPLOAD_PRESET from your Cloudinary account.',
      );
    }
    if (bytes.isEmpty || bytes.lengthInBytes > 10 * 1024 * 1024) {
      throw ArgumentError('Photo must be smaller than 10 MB.');
    }
    if (!const {'image/jpeg', 'image/png', 'image/webp'}
        .contains(contentType)) {
      throw ArgumentError('Choose a JPEG, PNG, or WebP photo.');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.https(
        'api.cloudinary.com',
        '/v1_1/$_cloudName/image/upload',
      ),
    )
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: 'business.${_extensionFor(contentType)}',
          contentType: MediaType.parse(contentType),
        ),
      );

    late final http.StreamedResponse response;
    try {
      response = await _client.send(request).timeout(
            const Duration(seconds: 60),
          );
    } on TimeoutException {
      throw StateError(
          'Cloudinary upload timed out. Check the connection and retry.');
    } on http.ClientException catch (error) {
      throw StateError('Could not connect to Cloudinary: ${error.message}');
    }
    final body = await response.stream.bytesToString();
    Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw StateError(
        'Cloudinary returned an unreadable response (HTTP ${response.statusCode}).',
      );
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded is! Map<String, dynamic> ||
        decoded['secure_url'] is! String) {
      final message = decoded is Map<String, dynamic>
          ? decoded['error'] is Map<String, dynamic>
              ? (decoded['error'] as Map<String, dynamic>)['message']
              : decoded['message']
          : null;
      throw StateError(
        'Cloudinary upload failed (${response.statusCode})'
        '${message == null ? '.' : ': $message'}',
      );
    }
    return decoded['secure_url'] as String;
  }

  String _extensionFor(String contentType) => switch (contentType) {
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        'image/webp' => 'webp',
        _ => throw ArgumentError('Unsupported image content type.'),
      };
}
