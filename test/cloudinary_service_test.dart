import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:musiri_in_hands/services/cloudinary_service.dart';

void main() {
  test('uploads an image with the configured preset and correct MIME type',
      () async {
    var requestSent = false;
    final client = MockClient((request) async {
      requestSent = true;
      expect(request.url.host, 'api.cloudinary.com');
      expect(request.url.path, '/v1_1/test-cloud/image/upload');
      expect(request.headers['content-type'], contains('multipart/form-data'));
      expect(request.body, contains('test-preset'));
      expect(request.body, contains('content-type: image/png'));
      expect(request.body, isNot(contains('musiri-in-hands/businesses')));
      return http.Response(
        '{"secure_url":"https://res.cloudinary.com/test/image/upload/sample.png"}',
        200,
      );
    });
    final service = CloudinaryService(
      cloudName: 'test-cloud',
      uploadPreset: 'test-preset',
      client: client,
    );

    final url = await service.uploadImage(
      Uint8List.fromList([1, 2, 3]),
      contentType: 'image/png',
    );

    expect(requestSent, isTrue);
    expect(
      url,
      'https://res.cloudinary.com/test/image/upload/sample.png',
    );
  });

  test('shows the Cloudinary response when upload fails', () async {
    final client = MockClient((_) async => http.Response(
          '{"error":{"message":"Upload preset must be unsigned"}}',
          400,
        ));
    final service = CloudinaryService(
      cloudName: 'test-cloud',
      uploadPreset: 'test-preset',
      client: client,
    );

    await expectLater(
      service.uploadImage(
        Uint8List.fromList([1, 2, 3]),
        contentType: 'image/jpeg',
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('Upload preset must be unsigned'),
        ),
      ),
    );
  });
}
