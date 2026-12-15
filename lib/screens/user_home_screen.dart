import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/business.dart';
import 'business_detail_screen.dart';
import '../widgets/rating_summary.dart';

class UserHomeScreen extends StatefulWidget {
  final List<Business> businesses;
  final VoidCallback onAdminLogin;
  final Future<int?> Function(String businessId) loadMyRating;
  final Future<void> Function(String businessId, int rating) submitRating;
  final VoidCallback onRatingSubmitted;

  const UserHomeScreen({
    super.key,
    required this.businesses,
    required this.onAdminLogin,
    required this.loadMyRating,
    required this.submitRating,
    required this.onRatingSubmitted,
  });

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  String _searchText = '';
  String _selectedCategory = 'All';

  Future<void> _openBusinessMap(Business business) async {
    final query = business.latitude != null && business.longitude != null
        ? '${business.latitude},${business.longitude}'
        : [
            business.name,
            business.address,
            business.location,
          ].where((part) => part.trim().isNotEmpty).join(', ');
    if (query.isEmpty) {
      _showActionError('No shop address or map coordinates are available.');
      return;
    }

    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {'api': '1', 'query': query},
    );
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _showActionError('Could not open Google Maps.');
      }
    } catch (error) {
      _showActionError('Could not open Google Maps: $error');
    }
  }

  Future<void> _callBusiness(Business business) async {
    final phone = business.phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (phone.isEmpty) {
      _showActionError('No phone number is available for ${business.name}.');
      return;
    }

    try {
      final launched = await launchUrl(
        Uri(scheme: 'tel', path: phone),
        mode: LaunchMode.externalApplication,
      );
      if (!launched) _showActionError('Could not open the phone dialer.');
    } catch (error) {
      _showActionError('Could not open the phone dialer: $error');
    }
  }

  void _showActionError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _openBusinessDetails(Business business) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BusinessDetailScreen(
          business: business,
          loadMyRating: widget.loadMyRating,
          submitRating: widget.submitRating,
          onRatingSubmitted: widget.onRatingSubmitted,
          onOpenMap: () => _openBusinessMap(business),
          onCall: () => _callBusiness(business),
        ),
      ),
    );
  }

  List<Business> get _filteredBusinesses {
    final query = _searchText.trim().toLowerCase();
    return widget.businesses.where((business) {
      final matchesCategory =
          _selectedCategory == 'All' || business.category == _selectedCategory;
      final matchesQuery = query.isEmpty ||
          business.name.toLowerCase().contains(query) ||
          business.category.toLowerCase().contains(query) ||
          business.location.toLowerCase().contains(query) ||
          business.description.toLowerCase().contains(query) ||
          business.items.any((item) => item.toLowerCase().contains(query));
      return matchesCategory && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final categories = <String>[
      'All',
      ...widget.businesses.map((b) => b.category).toSet()
    ];

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: widget.onAdminLogin,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.storefront_rounded),
              SizedBox(width: 10),
              Text('Musiri in Hands'),
            ],
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF123C36), Color(0xFF247A68)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF123C36).withValues(alpha: 0.18),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'YOUR TOWN, AT YOUR FINGERTIPS',
                            style: TextStyle(
                              color: Color(0xFFD2EEE4),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Discover Musiri',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Find local shops, gyms and services near you.',
                            style: TextStyle(
                              color: Color(0xFFE3F2ED),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12),
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Color(0x33FFFFFF),
                      child: Icon(
                        Icons.explore_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                decoration: InputDecoration(
                  hintText: 'What are you looking for?',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE2E8E5)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        const BorderSide(color: Color(0xFF247A68), width: 1.5),
                  ),
                ),
                onChanged: (value) => setState(() => _searchText = value),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final isSelected = category == _selectedCategory;
                    return ChoiceChip(
                      label: Text(category),
                      selected: isSelected,
                      showCheckmark: false,
                      selectedColor: const Color(0xFF1D6759),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: isSelected
                            ? const Color(0xFF1D6759)
                            : const Color(0xFFE2E8E5),
                      ),
                      onSelected: (_) =>
                          setState(() => _selectedCategory = category),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _searchText.isEmpty && _selectedCategory == 'All'
                      ? 'Local favorites'
                      : '${_filteredBusinesses.length} results',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _filteredBusinesses.isEmpty
                    ? const Center(
                        child:
                            Text('No items found for this search or category.'),
                      )
                    : ListView.separated(
                        itemCount: _filteredBusinesses.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final business = _filteredBusinesses[index];
                          final imageUrl = business.imageUrls.isNotEmpty
                              ? business.imageUrls.first
                              : business.imageUrl;
                          return Card(
                            elevation: 1,
                            shadowColor: const Color(0x1A143E36),
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                              side: const BorderSide(color: Color(0xFFE9EEEB)),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _openBusinessDetails(business),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  imageUrl.isEmpty
                                      ? Container(
                                          height: 128,
                                          width: double.infinity,
                                          color: const Color(0xFFE6F0EC),
                                          child: const Center(
                                            child: Icon(
                                              Icons.storefront_rounded,
                                              color: Color(0xFF247A68),
                                              size: 44,
                                            ),
                                          ),
                                        )
                                      : Image.network(
                                          imageUrl,
                                          height: 128,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                            height: 128,
                                            color: const Color(0xFFE6F0EC),
                                            child: const Center(
                                              child: Icon(
                                                Icons.storefront_rounded,
                                                color: Color(0xFF247A68),
                                                size: 44,
                                              ),
                                            ),
                                          ),
                                        ),
                                  Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE6F0EC),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                business.category,
                                                style: const TextStyle(
                                                    color: Color(0xFF1D6759),
                                                    fontWeight:
                                                        FontWeight.bold),
                                              ),
                                            ),
                                            RatingSummary(
                                              rating: business.rating,
                                              count: business.ratingCount,
                                              starSize: 16,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 7),
                                        Text(
                                          business.name,
                                          style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          business.description,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.location_on_outlined,
                                              color: Color(0xFF247A68),
                                              size: 16,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                business.address.isEmpty
                                                    ? business.location
                                                    : '${business.address}, ${business.location}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Color(0xFF53645D),
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Text(
                                              'Details ›',
                                              style: TextStyle(
                                                color: Color(0xFF1D6759),
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
