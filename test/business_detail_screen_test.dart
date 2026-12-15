import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musiri_in_hands/models/business.dart';
import 'package:musiri_in_hands/screens/business_detail_screen.dart';

void main() {
  testWidgets('submits one customer rating and updates the detail page',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    int? submittedRating;
    const business = Business(
      id: 'business-id',
      name: 'Test Gym',
      category: 'Gyms',
      location: 'Musiri',
      address: 'Main Road',
      phone: '9876543210',
      description: 'A local gym',
      items: ['Fitness'],
      imageUrl: '',
      rating: 0,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BusinessDetailScreen(
          business: business,
          loadMyRating: (_) async => null,
          submitRating: (_, rating) async => submittedRating = rating,
          onRatingSubmitted: () {},
          onOpenMap: () {},
          onCall: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('4 stars'));
    await tester.pump();
    await tester.tap(find.text('Submit rating'));
    await tester.pumpAndSettle();

    expect(submittedRating, 4);
    expect(find.text('Your rating: 4 out of 5'), findsOneWidget);
    expect(find.text('4.0 (1)'), findsOneWidget);
    expect(find.text('Submit rating'), findsNothing);
  });
}
