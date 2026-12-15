import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musiri_in_hands/models/business.dart';
import 'package:musiri_in_hands/screens/user_home_screen.dart';

void main() {
  testWidgets('hides admin login and opens it from the title gesture',
      (tester) async {
    var adminLoginOpened = false;

    await tester.pumpWidget(
      MaterialApp(
        home: UserHomeScreen(
          businesses: const <Business>[],
          onAdminLogin: () => adminLoginOpened = true,
          loadMyRating: (_) async => null,
          submitRating: (_, __) async {},
          onRatingSubmitted: () {},
        ),
      ),
    );

    expect(find.text('Admin Login'), findsNothing);
    expect(find.text('Discover Musiri'), findsOneWidget);
    expect(find.text('What are you looking for?'), findsOneWidget);

    await tester.longPress(find.text('Musiri in Hands'));
    expect(adminLoginOpened, isTrue);
  });
}
