import 'package:flutter_test/flutter_test.dart';

import 'package:musiri_in_hands/models/business.dart';

void main() {
  test('Business converts to and from Supabase data', () {
    const business = Business(
      id: 'business-id',
      name: 'Test Shop',
      category: 'Shops',
      location: 'Musiri',
      address: 'Main Road',
      phone: '9876543210',
      description: 'A test shop',
      items: ['General service'],
      imageUrl: '',
      rating: 0,
      latitude: 10.952,
      longitude: 78.425,
    );

    final restored = Business.fromSupabase({
      'id': business.id,
      ...business.toSupabase(),
    });

    expect(restored.name, business.name);
    expect(restored.category, business.category);
    expect(restored.items, business.items);
    expect(restored.imageUrl, business.imageUrl);
    expect(restored.latitude, business.latitude);
    expect(restored.longitude, business.longitude);
  });

  test('Business reads a gallery and legacy single-photo records', () {
    final gallery = Business.fromSupabase({
      'id': 'business-id',
      'name': 'Test Shop',
      'category': 'Shops',
      'location': 'Musiri',
      'address': 'Main Road',
      'phone': '9876543210',
      'description': 'A test shop',
      'items': <String>[],
      'image_url': 'https://images.example/old.jpg',
      'image_urls': <String>['https://images.example/one.jpg'],
      'rating': 4.5,
      'rating_count': 2,
    });
    final legacy = Business.fromSupabase({
      'id': 'legacy-id',
      'name': 'Legacy Shop',
      'category': 'Shops',
      'location': 'Musiri',
      'address': 'Main Road',
      'phone': '',
      'description': '',
      'items': <String>[],
      'image_url': 'https://images.example/old.jpg',
      'image_urls': <String>[],
    });

    expect(gallery.imageUrls, ['https://images.example/one.jpg']);
    expect(gallery.ratingCount, 2);
    expect(legacy.imageUrls, ['https://images.example/old.jpg']);
    expect(legacy.rating, 0);
  });
}
