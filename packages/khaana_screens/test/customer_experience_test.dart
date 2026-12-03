import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khaana_screens/khaana_screens.dart';

void main() {
  testWidgets('home is a searchable kitchen list without a page title', (tester) async {
    await tester.pumpWidget(KhaanaApp(role: 'customer', api: MemoryKhaanaApi(), homeId: 'E3-US1-UI1'));
    await tester.pump();
    await tester.pump();

    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Home')), findsNothing);
    expect(find.text('Browse open kitchens'), findsNothing);
    expect(find.text('Open now'), findsOneWidget);
    expect(find.text('Busy'), findsOneWidget);
    expect(find.text('Quiet'), findsOneWidget);
    expect(find.text('Opens at 12:00 pm'), findsOneWidget);
    expect(find.text('Next 6:30 pm'), findsOneWidget);

    await tester.tap(find.text('Open now'));
    await tester.pump();
    expect(find.text('Margalla Grill'), findsNothing);
    expect(find.text('BakeCharm'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'karahi');
    await tester.pump();
    expect(find.text('Lazeez Karahi'), findsOneWidget);
    expect(find.text('BakeCharm'), findsNothing);
  });

  testWidgets('tracking stays on one screen and follows kitchen status', (tester) async {
    final api = MemoryKhaanaApi();
    final session = CheckoutSession();
    final placedAt = DateTime.utc(2026, 11, 17, 14).toIso8601String();
    api.orders.add({
      'id': 'KG-1042',
      'status': 'new',
      'slotLabel': '7:40 PM',
      'total': 2030,
      'payment': 'Cash on delivery',
      'vendorName': 'BakeCharm',
      'code': '482100',
      'lines': [
        {'name': 'Chocolate fudge cake', 'qty': 1},
      ],
      'events': {'placed': placedAt},
      'createdAt': placedAt,
    });
    session.rememberOrder(api.orders.first);

    await tester.pumpWidget(KhaanaApp(role: 'customer', api: api, homeId: 'E3-US1-UI1', session: session));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('track-banner')), findsOneWidget);
    await tester.tap(find.byKey(const Key('track-banner')));
    await tester.pump();
    await tester.pump();

    expect(find.text('Ready by 7:40 pm'), findsOneWidget);
    expect(find.text('Hamza Ali'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const Key('step-current'))).data, 'Placed');
    expect(find.text('Order KG-1042'), findsOneWidget);

    await api.advance('KG-1042', 'accept');
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const Key('step-current'))).data, 'Preparing');

    await api.advance('KG-1042', 'ready');
    await api.advance('KG-1042', 'pickup');
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('On the way'), findsWidgets);
    expect(find.text('Hamza Ali'), findsOneWidget);
    expect(find.text('Code 482100'), findsOneWidget);

    await tester.tap(find.text('Help'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Report a problem'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Complaint form'), findsWidgets);

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    expect(find.text('On the way'), findsWidgets);
    expect(find.text('Hamza Ali'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Search kitchens'), findsOneWidget);
  });

  testWidgets('tracking shows the rider as soon as the kitchen marks the order ready', (tester) async {
    final api = MemoryKhaanaApi();
    final session = CheckoutSession();
    final placedAt = DateTime.utc(2026, 11, 17, 14).toIso8601String();
    api.orders.add({
      'id': 'KG-1042',
      'status': 'preparing',
      'slotLabel': '7:40 PM',
      'total': 2030,
      'payment': 'Cash on delivery',
      'vendorName': 'BakeCharm',
      'code': '482100',
      'lines': [
        {'name': 'Chocolate fudge cake', 'qty': 1},
      ],
      'events': {'placed': placedAt, 'accepted': placedAt},
      'createdAt': placedAt,
    });
    session.rememberOrder(api.orders.first);

    await tester.pumpWidget(KhaanaApp(role: 'customer', api: api, homeId: 'E17-US1-UI1', session: session));
    await tester.pump();
    await tester.pump();
    expect(find.text('Hamza Ali'), findsNothing);

    await api.advance('KG-1042', 'ready');
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('Ready now'), findsOneWidget);
    expect(find.text('Hamza Ali'), findsOneWidget);
    expect(find.text('Motorbike'), findsOneWidget);
  });

  testWidgets('brand logo is visible across customer and rider screens', (tester) async {
    final checks = [
      ('customer', 'E1-US1-UI3'),
      ('customer', 'E3-US1-UI1'),
      ('customer', 'E17-US1-UI1'),
      ('customer', 'E3-US1-UI2'),
      ('rider', 'E1-US2-UI2'),
      ('rider', 'E13-US2-UI2'),
    ];
    for (final (role, screenId) in checks) {
      await tester.pumpWidget(KhaanaApp(key: ValueKey('$role-$screenId'), role: role, api: MemoryKhaanaApi(), homeId: screenId));
      await tester.pump();
      await tester.pump();
      expect(find.byType(BrandLogo), findsAtLeastNWidgets(1), reason: '$role $screenId');
      expect(find.descendant(of: find.byType(BrandLogo), matching: find.byType(Image)), findsAtLeastNWidgets(1), reason: '$role $screenId image');
    }
  });

  testWidgets('customer can rate and review rider from a delivered order and rider ratings screen updates', (tester) async {
    final api = MemoryKhaanaApi();
    final deliveredAt = DateTime.utc(2026, 12, 3, 18).toIso8601String();
    api.orders.add({
      'id': 'KG-1099',
      'status': 'delivered',
      'slotLabel': '7:00 PM',
      'total': 2030,
      'payment': 'Cash on delivery',
      'vendorName': 'BakeCharm',
      'customer': 'Ayesha Khan',
      'code': '482100',
      'riderId': 'rider',
      'rider': {'id': 'rider', 'name': 'Hamza Ali', 'vehicle': 'Motorbike'},
      'lines': [
        {'name': 'Chocolate fudge cake', 'qty': 1},
      ],
      'events': {'placed': deliveredAt, 'accepted': deliveredAt, 'preparing': deliveredAt, 'ready': deliveredAt, 'onTheWay': deliveredAt, 'delivered': deliveredAt},
      'createdAt': deliveredAt,
    });

    await tester.pumpWidget(KhaanaApp(role: 'customer', api: api, homeId: 'E3-US1-UI1'));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Orders'));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('KG-1099'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Hamza Ali'), findsOneWidget);
    expect(find.text('Motorbike'), findsOneWidget);
    expect(find.text('Code 482100'), findsOneWidget);
    expect(find.text('Leave a review'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('submit-rider-rating')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('submit-rider-rating')));
    await tester.pump();
    expect(find.text('Please select a star rating.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('rider-rating-star-5')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('rider-rating-star-5')));
    await tester.pump();

    await tester.enterText(find.byKey(const Key('rider-review-input')), 'Super polite and right on time');
    await tester.pump();

    await tester.ensureVisible(find.byKey(const Key('submit-rider-rating')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('submit-rider-rating')));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Thanks! Saved 5 ★ review for Hamza Ali.'), findsOneWidget);
    expect(api.riderRatings.first['orderId'], 'KG-1099');
    expect(api.riderRatings.first['rating'], 5);
    expect(api.riderRatings.first['comment'], 'Super polite and right on time');

    await tester.pumpWidget(KhaanaApp(key: const ValueKey('rider-verify'), role: 'rider', api: api, homeId: 'E13-US2-UI2'));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('My ratings'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Based on 4 customer ratings'), findsOneWidget);
    expect(find.text('Ayesha Khan · KG-1099'), findsOneWidget);
    expect(find.text('Super polite and right on time'), findsOneWidget);
  });
}
