import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerRatingService {
  CustomerRatingService(this._client);

  static const _reviewerPreferenceKey = 'anonymous_rating_reviewer_id';

  final SupabaseClient _client;
  String? _reviewerId;

  Future<String> _getReviewerId() async {
    if (_reviewerId case final id?) return id;
    final preferences = await SharedPreferences.getInstance();
    final savedId = preferences.getString(_reviewerPreferenceKey);
    if (savedId != null) {
      return _reviewerId = savedId;
    }

    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0'));
    final compact = hex.join();
    final id = '${compact.substring(0, 8)}-${compact.substring(8, 12)}-'
        '${compact.substring(12, 16)}-${compact.substring(16, 20)}-'
        '${compact.substring(20)}';
    await preferences.setString(_reviewerPreferenceKey, id);
    return _reviewerId = id;
  }

  Future<int?> getMyRating(String businessId) async {
    final reviewerId = await _getReviewerId();
    final rating = await _client.rpc(
      'get_business_rating_for_reviewer',
      params: {
        'p_business_id': businessId,
        'p_reviewer_id': reviewerId,
      },
    );
    return (rating as num?)?.toInt();
  }

  Future<void> submitRating(String businessId, int rating) async {
    if (rating < 1 || rating > 5) {
      throw ArgumentError.value(rating, 'rating', 'Must be between 1 and 5.');
    }
    final reviewerId = await _getReviewerId();
    try {
      await _client.rpc(
        'submit_business_rating',
        params: {
          'p_business_id': businessId,
          'p_reviewer_id': reviewerId,
          'p_rating': rating,
        },
      );
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw StateError('You have already rated this business.');
      }
      if (error.code == 'PGRST202' || error.code == '42883') {
        throw StateError(
          'Ratings are not enabled in the database yet. '
          'An admin must run supabase_ratings_and_images_setup.sql in Supabase SQL Editor.',
        );
      }
      throw StateError('Supabase could not save the rating: ${error.message}');
    }
  }
}
