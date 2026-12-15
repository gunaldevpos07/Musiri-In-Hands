import 'package:flutter/material.dart';

import '../models/business.dart';
import '../widgets/rating_summary.dart';

class BusinessDetailScreen extends StatefulWidget {
  final Business business;
  final Future<int?> Function(String businessId) loadMyRating;
  final Future<void> Function(String businessId, int rating) submitRating;
  final VoidCallback onRatingSubmitted;
  final VoidCallback onOpenMap;
  final VoidCallback onCall;

  const BusinessDetailScreen({
    super.key,
    required this.business,
    required this.loadMyRating,
    required this.submitRating,
    required this.onRatingSubmitted,
    required this.onOpenMap,
    required this.onCall,
  });

  @override
  State<BusinessDetailScreen> createState() => _BusinessDetailScreenState();
}

class _BusinessDetailScreenState extends State<BusinessDetailScreen> {
  int? _myRating;
  int? _selectedRating;
  bool _loadingRating = true;
  bool _savingRating = false;
  String? _ratingError;
  int _activePhoto = 0;
  late double _averageRating;
  late int _ratingCount;

  List<String> get _photos {
    final photos = widget.business.imageUrls.isNotEmpty
        ? widget.business.imageUrls
        : widget.business.imageUrl.isNotEmpty
            ? [widget.business.imageUrl]
            : <String>[];
    return photos;
  }

  @override
  void initState() {
    super.initState();
    _averageRating = widget.business.rating;
    _ratingCount = widget.business.ratingCount;
    _loadMyRating();
  }

  Future<void> _loadMyRating() async {
    try {
      final rating = await widget.loadMyRating(widget.business.id);
      if (mounted) setState(() => _myRating = rating);
    } catch (error) {
      if (mounted) {
        setState(() => _ratingError = 'Could not load your rating: $error');
      }
    } finally {
      if (mounted) setState(() => _loadingRating = false);
    }
  }

  Future<void> _submitRating() async {
    final rating = _selectedRating;
    if (rating == null || _savingRating) return;
    setState(() {
      _savingRating = true;
      _ratingError = null;
    });
    try {
      await widget.submitRating(widget.business.id, rating);
      if (!mounted) return;
      setState(() {
        _myRating = rating;
        _selectedRating = null;
        _averageRating = _ratingCount == 0
            ? rating.toDouble()
            : ((_averageRating * _ratingCount) + rating) / (_ratingCount + 1);
        _ratingCount++;
      });
      widget.onRatingSubmitted();
    } catch (error) {
      if (mounted) {
        setState(() => _ratingError = 'Could not save your rating: $error');
      }
    } finally {
      if (mounted) setState(() => _savingRating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final business = widget.business;
    final photos = _photos;
    return Scaffold(
      appBar: AppBar(title: Text(business.name)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            SizedBox(
              height: 290,
              child: photos.isEmpty
                  ? Container(
                      color: const Color(0xFFE6F0EC),
                      child: const Icon(
                        Icons.storefront_rounded,
                        size: 64,
                        color: Color(0xFF247A68),
                      ),
                    )
                  : PageView.builder(
                      itemCount: photos.length,
                      onPageChanged: (index) =>
                          setState(() => _activePhoto = index),
                      itemBuilder: (context, index) => Image.network(
                        photos[index],
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: const Color(0xFFE6F0EC),
                          child: const Icon(
                            Icons.broken_image_outlined,
                            size: 56,
                            color: Color(0xFF247A68),
                          ),
                        ),
                      ),
                    ),
            ),
            if (photos.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    photos.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: index == _activePhoto ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: index == _activePhoto
                            ? const Color(0xFF1D6759)
                            : const Color(0xFFD2DDD7),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Chip(
                    avatar: const Icon(
                      Icons.storefront_outlined,
                      size: 17,
                      color: Color(0xFF1D6759),
                    ),
                    label: Text(business.category),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    business.name,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 6),
                  RatingSummary(
                    rating: _averageRating,
                    count: _ratingCount,
                    starSize: 22,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    business.description,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          height: 1.5,
                          color: const Color(0xFF53645D),
                        ),
                  ),
                  if (business.items.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'What they offer',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: business.items
                          .map(
                            (item) => Chip(
                              avatar: const Icon(
                                Icons.check_circle_outline,
                                size: 17,
                                color: Color(0xFF247A68),
                              ),
                              label: Text(item),
                              backgroundColor: Colors.white,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Visit or contact',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.location_on_outlined,
                      color: Color(0xFF247A68),
                    ),
                    title: Text(business.address),
                    subtitle: Text(business.location),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: widget.onOpenMap,
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.phone_outlined,
                      color: Color(0xFF247A68),
                    ),
                    title: Text(business.phone),
                    trailing: const Icon(Icons.call_outlined),
                    onTap: widget.onCall,
                  ),
                  const SizedBox(height: 20),
                  Card(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(color: Color(0xFFE4EBE6)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rate this ${business.category.toLowerCase()}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _myRating == null
                                ? 'How was your experience?'
                                : 'Your rating: $_myRating out of 5',
                            style: const TextStyle(color: Color(0xFF65756E)),
                          ),
                          const SizedBox(height: 8),
                          if (_loadingRating)
                            const LinearProgressIndicator()
                          else if (_myRating != null)
                            _StarRating(
                              rating: _myRating!,
                            )
                          else
                            _StarRating(
                              rating: _selectedRating ?? 0,
                              onChanged: (rating) =>
                                  setState(() => _selectedRating = rating),
                            ),
                          if (_myRating == null && !_loadingRating)
                            const Text(
                              'Choose from 1 to 5 stars',
                              style: TextStyle(
                                color: Color(0xFF718078),
                                fontSize: 12,
                              ),
                            ),
                          if (_ratingError != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _ratingError!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                          if (_myRating == null && !_loadingRating) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed:
                                    _selectedRating == null || _savingRating
                                        ? null
                                        : _submitRating,
                                child: _savingRating
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Submit rating'),
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          const Text(
                            'The average and rating count update automatically after votes are saved. One rating per app installation.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF718078),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StarRating extends StatelessWidget {
  final int rating;
  final ValueChanged<int>? onChanged;

  const _StarRating({required this.rating, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (index) => IconButton(
          tooltip: '${index + 1} star${index == 0 ? '' : 's'}',
          visualDensity: VisualDensity.compact,
          onPressed: onChanged == null ? null : () => onChanged!(index + 1),
          icon: Icon(
            index < rating ? Icons.star_rounded : Icons.star_outline_rounded,
            color: const Color(0xFFE6A21A),
            size: 34,
          ),
        ),
      ),
    );
  }
}
