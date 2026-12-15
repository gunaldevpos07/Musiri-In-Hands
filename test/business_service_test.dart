import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:musiri_in_hands/services/business_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('renames only the business name and returns the saved row', () async {
    http.Request? capturedRequest;
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-publishable-key',
      httpClient: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'id': '00000000-0000-0000-0000-000000000001',
            'name': 'Updated Shop',
            'category': 'Shops',
            'location': 'Musiri',
            'address': 'Main Road',
            'phone': '9876543210',
            'description': 'Local shop',
            'items': ['General service'],
            'image_url': '',
            'image_urls': <String>[],
            'rating': 0,
            'rating_count': 0,
          }),
          200,
          request: request,
        );
      }),
    );
    final service = BusinessService(client);

    final updated = await service.renameBusiness(
      '00000000-0000-0000-0000-000000000001',
      '  Updated Shop  ',
    );

    expect(capturedRequest?.method, 'PATCH');
    expect(
      capturedRequest?.url.path,
      '/rest/v1/businesses',
    );
    expect(capturedRequest?.url.queryParameters['id'],
        'eq.00000000-0000-0000-0000-000000000001');
    expect(jsonDecode(capturedRequest!.body), {'name': 'Updated Shop'});
    expect(updated.name, 'Updated Shop');
    await client.dispose();
  });
}
