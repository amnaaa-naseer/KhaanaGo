import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khaana_screens/khaana_screens.dart';

void main() {
  testWidgets('rider home shows the pickup alert and then the delivery step', (tester) async {
    final api = MemoryKhaanaApi();
    api.orders.add({
      'id': 'KG-1042',
      'status': 'ready',
      'slotLabel': '7:40 PM',
      'vendorName': 'BakeCharm',
      'code': '482100',
      'riderId': 'rider',
      'rider': {'id': 'rider', 'name': 'Hamza Ali', 'vehicle': 'Motorbike'},
    });
    api.alerts.add({
      'id': 'ALERT-KG-1042',
      'type': 'pickup',
      'orderId': 'KG-1042',
      'riderId': 'rider',
      'status': 'open',
      'vendorName': 'BakeCharm',
      'slotLabel': '7:40 PM',
    });

    await tester.pumpWidget(KhaanaApp(role: 'rider', api: api, homeId: 'E13-US2-UI2'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Pickup alert'), findsOneWidget);
    expect(find.textContaining('KG-1042'), findsOneWidget);
    expect(find.text('Pick up'), findsOneWidget);
    expect(find.text('Deliver'), findsNothing);

    await tester.tap(find.text('Pick up'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Pick up'), findsNothing);
    expect(find.text('Out for delivery'), findsOneWidget);
    expect(find.text('6-digit delivery code'), findsOneWidget);
    expect(find.text('Deliver'), findsOneWidget);
    expect(find.text('Picked up KG-1042. Enter the delivery code when you arrive.'), findsOneWidget);
    expect(find.textContaining('409'), findsNothing);

    await tester.tap(find.text('Deliver'));
    await tester.pump();
    await tester.pump();
    expect(find.text('That code does not match. The delivery stays incomplete.'), findsOneWidget);
  });

  testWidgets('rider home never shows customer ordering menus and follows delivery-only navigation', (tester) async {
    final api = MemoryKhaanaApi();
    api.orders.add({
      'id': 'KG-1050',
      'status': 'ready',
      'slotLabel': '7:30 PM',
      'vendorName': 'BakeCharm',
      'customer': 'Ayesha Khan',
      'code': '123456',
      'riderId': 'rider',
      'rider': {'id': 'rider', 'name': 'Hamza Ali', 'vehicle': 'Motorbike'},
    });

    await tester.pumpWidget(KhaanaApp(role: 'rider', api: api, homeId: 'E13-US2-UI2'));
    await tester.pump();
    await tester.pump();

    // Never shows restaurant ordering cards, customer checkout actions, or "offline and online" header text
    expect(find.text('Home: offline and online'), findsNothing);
    expect(find.text('Lazeez Karahi'), findsNothing);
    expect(find.text('Margalla Grill'), findsNothing);
    expect(find.text('Add to cart'), findsNothing);
    expect(find.text('Place order'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);

    // Navigate through rider-only tabs: Deliveries -> Earnings -> Profile -> Settings
    await tester.tap(find.text('Deliveries'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Pickup at BakeCharm'), findsOneWidget);

    await tester.tap(find.text('Pick up'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Head to drop-off'), findsWidgets);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.tap(find.text('Deliver'));
    await tester.pump();
    await tester.pump();
    expect(find.text('KG-1050 delivered'), findsOneWidget);

    await tester.tap(find.text('Earnings'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Rs 180'), findsWidgets);

    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Hamza Ali'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Navigation preference'), findsOneWidget);
    expect(find.text('Chocolate fudge cake'), findsNothing);
  });

  testWidgets('rider profile opens My ratings and displays rider average and reviews', (tester) async {
    final api = MemoryKhaanaApi();
    await tester.pumpWidget(KhaanaApp(role: 'rider', api: api, homeId: 'E13-US2-UI2'));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Hamza Ali'), findsOneWidget);
    await tester.tap(find.text('My ratings'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Rider rating overview'), findsOneWidget);
    expect(find.text('4.7'), findsOneWidget);
    expect(find.text('Based on 3 customer ratings'), findsOneWidget);
    expect(find.text('Ayesha Khan · KG-1039'), findsOneWidget);
    expect(find.text('Arrived right on time and handled the cake carefully.'), findsOneWidget);
    expect(find.text('Shift earnings'), findsNothing);
  });

  testWidgets('rider Profile -> My ratings opens ratings screen and updates automatically when customer adds a review', (tester) async {
    final api = MemoryKhaanaApi();
    final deliveredAt = DateTime.utc(2026, 12, 3, 18).toIso8601String();
    api.orders.add({
      'id': 'KG-1105',
      'status': 'delivered',
      'slotLabel': '7:00 PM',
      'total': 2030,
      'payment': 'Cash on delivery',
      'vendorName': 'BakeCharm',
      'customer': 'Ayesha Khan',
      'code': '482100',
      'riderId': 'rider',
      'rider': {'id': 'rider', 'name': 'Hamza Ali', 'vehicle': 'Motorbike'},
      'events': {'placed': deliveredAt, 'delivered': deliveredAt},
      'createdAt': deliveredAt,
    });

    await tester.pumpWidget(KhaanaApp(role: 'rider', api: api, homeId: 'E13-US2-UI2'));
    await tester.pump();
    await tester.pump();

    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Ratings')), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('My ratings'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Rider rating overview'), findsOneWidget);
    expect(find.text('Based on 3 customer ratings'), findsOneWidget);

    await api.rateRider('KG-1105', rating: 5, comment: 'Very fast delivery and polite!');
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    expect(find.text('Based on 4 customer ratings'), findsOneWidget);
    expect(find.text('Ayesha Khan · KG-1105'), findsOneWidget);
    expect(find.text('Very fast delivery and polite!'), findsOneWidget);
  });
}
