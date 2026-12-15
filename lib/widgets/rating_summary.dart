import 'package:flutter/material.dart';

class RatingSummary extends StatelessWidget {
  final double rating;
  final int count;
  final double starSize;

  const RatingSummary({
    super.key,
    required this.rating,
    required this.count,
    this.starSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    final normalizedRating = rating.clamp(0.0, 5.0);
    return Semantics(
      label: count == 0
          ? 'No ratings yet, out of 5 stars'
          : '${normalizedRating.toStringAsFixed(1)} out of 5 stars, $count ${count == 1 ? 'rating' : 'ratings'}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...List.generate(5, (index) {
            final fill = (normalizedRating - index).clamp(0.0, 1.0);
            final icon = fill >= 0.75
                ? Icons.star_rounded
                : fill >= 0.25
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded;
            return Icon(
              icon,
              size: starSize,
              color: count == 0
                  ? const Color(0xFFB9C5BF)
                  : const Color(0xFFE6A21A),
            );
          }),
          const SizedBox(width: 5),
          Text(
            count == 0
                ? 'Not rated'
                : '${normalizedRating.toStringAsFixed(1)} ($count)',
            style: const TextStyle(
              color: Color(0xFF53645D),
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
