import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:musiri_in_hands/services/customer_rating_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('submits ratings through the database transaction RPC', () async {
    http.Request? capturedRequest;
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-publishable-key',
      httpClient: MockClient((request) async {
        capturedRequest = request;
        return http.Response('true', 200, request: request);
      }),
    );
    final service = CustomerRatingService(client);

    await service.submitRating('00000000-0000-0000-0000-000000000001', 5);

    expect(
      capturedRequest?.url.path,
      '/rest/v1/rpc/submit_business_rating',
    );
    final body = jsonDecode(capturedRequest!.body) as Map<String, dynamic>;
    expect(body['p_business_id'], '00000000-0000-0000-0000-000000000001');
    expect(body['p_rating'], 5);
    expect(body['p_reviewer_id'], isA<String>());
    await client.dispose();
  });

  test('rejects ratings outside the supported range before network access',
      () async {
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-publishable-key',
      httpClient: MockClient((_) async => throw StateError('unexpected call')),
    );
    final service = CustomerRatingService(client);

    await expectLater(
      service.submitRating('business-id', 6),
      throwsA(isA<ArgumentError>()),
    );
    await client.dispose();
  });
}
