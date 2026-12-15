List<String> _imageUrlsFromSupabase(Map<String, dynamic> json) {
  final urls = (json['image_urls'] as List<dynamic>? ?? const [])
      .whereType<String>()
      .where((url) => url.isNotEmpty)
      .toList();
  if (urls.isNotEmpty) return urls;

  final legacyUrl = json['image_url'] as String?;
  return legacyUrl != null && legacyUrl.isNotEmpty ? [legacyUrl] : const [];
}

class Business {
  final String id;
  final String name;
  final String category;
  final String location;
  final String address;
  final String phone;
  final String description;
  final List<String> items;
  final String imageUrl;
  final List<String> imageUrls;
  final double rating;
  final int ratingCount;
  final double? latitude;
  final double? longitude;

  const Business({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.address,
    required this.phone,
    required this.description,
    required this.items,
    required this.imageUrl,
    required this.rating,
    this.imageUrls = const [],
    this.ratingCount = 0,
    this.latitude,
    this.longitude,
  });

  factory Business.fromJson(Map<String, dynamic> json) {
    return Business(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      location: json['location'] as String,
      address: json['address'] as String,
      phone: json['phone'] as String,
      description: json['description'] as String,
      items: List<String>.from(json['items'] as List<dynamic>),
      imageUrl: json['imageUrl'] as String,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      imageUrls: List<String>.from(
        json['imageUrls'] as List<dynamic>? ??
            ((json['imageUrl'] as String?)?.isNotEmpty == true
                ? [json['imageUrl'] as String? ?? '']
                : const []),
      ),
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  factory Business.fromSupabase(Map<String, dynamic> json) {
    return Business(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      location: json['location'] as String,
      address: json['address'] as String,
      phone: json['phone'] as String,
      description: json['description'] as String,
      items: List<String>.from(json['items'] as List<dynamic>? ?? const []),
      imageUrl: json['image_url'] as String? ?? '',
      imageUrls: _imageUrlsFromSupabase(json),
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toSupabase() {
    return {
      'name': name,
      'category': category,
      'location': location,
      'address': address,
      'phone': phone,
      'description': description,
      'items': items,
      'image_url': imageUrl,
      'image_urls':
          imageUrls.isEmpty && imageUrl.isNotEmpty ? [imageUrl] : imageUrls,
      'rating': rating,
      'rating_count': ratingCount,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'location': location,
      'address': address,
      'phone': phone,
      'description': description,
      'items': items,
      'imageUrl': imageUrl,
      'imageUrls': imageUrls,
      'rating': rating,
      'ratingCount': ratingCount,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
