import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musiri_in_hands/widgets/rating_summary.dart';

void main() {
  testWidgets('shows five filled stars and the calculated average at 5/5',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RatingSummary(rating: 5, count: 3),
        ),
      ),
    );

    expect(find.byIcon(Icons.star_rounded), findsNWidgets(5));
    expect(find.text('5.0 (3)'), findsOneWidget);
  });

  testWidgets('does not imply a perfect score before any ratings',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RatingSummary(rating: 0, count: 0),
        ),
      ),
    );

    expect(find.byIcon(Icons.star_outline_rounded), findsNWidgets(5));
    expect(find.text('Not rated'), findsOneWidget);
    expect(find.text('5.0'), findsNothing);
  });
}
