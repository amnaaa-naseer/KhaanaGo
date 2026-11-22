import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khaana_screens/khaana_screens.dart';

void main() {
  testWidgets('checkout selections survive screen changes and the placed order uses them', (tester) async {
    final api = MemoryKhaanaApi();
    final session = CheckoutSession();
    session.rememberOrder({'id': 'KG-1', 'status': 'preparing', 'slotLabel': '7:40 PM'});
    await tester.pumpWidget(KhaanaApp(role: 'customer', api: api, homeId: 'E3-US1-UI3', session: session));
    await tester.pump();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byKey(const Key('track-banner')), findsNothing);

    Future<void> tapLabel(String label) async {
      final finder = find.text(label);
      await tester.ensureVisible(finder);
      await tester.pump();
      await tester.tap(finder);
      await tester.pump();
      await tester.pump();
    }

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(session.qty, 2);

    await tapLabel('Add to cart');
    expect(find.text('Customization builder'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'No nuts');
    await tester.pump();
    await tapLabel('Save customization');
    expect(session.note, 'No nuts');
    expect(find.text('Cart'), findsWidgets);
    expect(find.textContaining('2 × Chocolate fudge cake'), findsOneWidget);

    await tapLabel('Choose delivery');
    await tapLabel('Choose a slot');
    await tapLabel('Hold this slot');
    await tapLabel('Review order');

    expect(find.textContaining('Total Rs ${session.total}'), findsOneWidget);
    expect(session.total, 1850 * 2 + 180);

    await tester.ensureVisible(find.text('Place order'));
    await tester.pump();
    await tester.tap(find.text('Place order'));
    await tester.pump();
    await tester.pump();

    expect(api.orders, isNotEmpty);
    expect(api.orders.first['lines'][0]['qty'], 2);
    expect(api.orders.first['lines'][0]['price'], 1850);
    expect(api.orders.first['lines'][0]['note'], 'No nuts');
    expect(api.orders.first['total'], 3880);
    expect(find.textContaining(api.orders.first['id'] as String), findsWidgets);
    expect(tester.widget<OrderProgressBar>(find.byType(OrderProgressBar)).progress.fraction, 1.0);
  });

  testWidgets('order progress bar starts empty on home and fills across each checkout step', (tester) async {
    final api = MemoryKhaanaApi();
    await tester.pumpWidget(KhaanaApp(role: 'customer', api: api, homeId: 'E3-US1-UI1'));
    await tester.pump();
    await tester.pump();

    OrderProgressStep currentProgress() => tester.widget<OrderProgressBar>(find.byType(OrderProgressBar)).progress;

    expect(currentProgress().step, 0);
    expect(currentProgress().fraction, 0.0);
    expect(find.byKey(const Key('order-progress-segment-0')), findsOneWidget);
    expect(find.byKey(const Key('order-progress-segment-8')), findsOneWidget);

    await tester.tap(find.text('BakeCharm'));
    await tester.pump();
    await tester.pump();
    expect(currentProgress().step, 1);

    await tester.tap(find.text('Chocolate fudge cake'));
    await tester.pump();
    await tester.pump();
    expect(currentProgress().step, 2);

    await tester.tap(find.text('Add to cart'));
    await tester.pump();
    await tester.pump();
    expect(currentProgress().step, 3);

    await tester.tap(find.text('Save customization'));
    await tester.pump();
    await tester.pump();
    expect(currentProgress().step, 4);

    await tester.tap(find.text('Choose delivery'));
    await tester.pump();
    await tester.pump();
    expect(currentProgress().step, 5);

    await tester.tap(find.text('Choose a slot'));
    await tester.pump();
    await tester.pump();
    expect(currentProgress().step, 6);

    await tester.tap(find.text('Hold this slot'));
    await tester.pump();
    await tester.pump();
    expect(currentProgress().step, 7);

    await tester.tap(find.text('Review order'));
    await tester.pump();
    await tester.pump();
    expect(currentProgress().step, 8);
  });

  test('a client price cannot replace the menu price', () async {
    final api = MemoryKhaanaApi();
    await api.holdSlot('1830');
    final order = await api.placeOrder({
      'slotId': '1830',
      'delivery': 'express',
      'payment': 'Cash on delivery',
      'lines': [
        {'id': 'cake', 'qty': 1, 'price': 1},
      ],
    });
    expect(order['food'], 1850);
    expect(order['total'], 2030);
  });
}
