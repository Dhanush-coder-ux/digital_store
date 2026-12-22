import 'package:digital_app/core/widgets/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

void main() {
  testWidgets('All bundled empty illustrations decode and paint', (
    tester,
  ) async {
    final items = <Widget>[];
    for (final art in EmptyArt.values) {
      final composition = await tester.runAsync(
        () => AssetLottie('assets/motion/${art.name}.json').load(),
      );
      expect(composition!.layers, isNotEmpty);
      expect(composition.duration, greaterThan(Duration.zero));
      items.add(Lottie(composition: composition, width: 180, height: 144));
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Wrap(children: items)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Compact empty views honor reduced motion', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: SizedBox(
              width: 260,
              height: 180,
              child: EmptyStateWidget(
                art: EmptyArt.search,
                title: 'No matches',
                subtitle: 'Try another search.',
              ),
            ),
          ),
        ),
      ),
    );
    final animation = tester.widget<LottieBuilder>(find.byType(LottieBuilder));
    expect(animation.animate, isFalse);
    expect(animation.repeat, isFalse);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
