import 'package:digital_app/widgets/shop_tab_stack.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Tab switches preserve scroll and pause hidden screens', (
    tester,
  ) async {
    final tabs = [
      ListView.builder(
        itemExtent: 50,
        itemCount: 50,
        itemBuilder: (_, index) => Text('Store $index'),
      ),
      const Text('Profile'),
    ];
    Future<void> select(int index) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ShopTabStack(index: index, screens: tabs),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await select(0);
    expect(find.text('Profile', skipOffstage: false), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();
    final list = tester.state<ScrollableState>(find.byType(Scrollable));
    final offset = list.position.pixels;
    expect(offset, greaterThan(0));
    await select(1);
    expect(TickerMode.of(list.context), isFalse);
    expect(find.text('Profile'), findsOneWidget);
    await select(0);
    expect(TickerMode.of(list.context), isTrue);
    expect(list.position.pixels, offset);
  });
}
