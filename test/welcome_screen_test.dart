import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:digital_app/screens/login_screen.dart';
import 'package:digital_app/core/auth/auth_provider.dart';
import 'package:digital_app/theme/app_theme.dart';

void main() {
  testWidgets('Welcome scrolls and opens email entry across viewport sizes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final size in [
      const Size(320, 568),
      const Size(844, 390),
      const Size(900, 1100),
      const Size(412, 915),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1200));
      expect(tester.takeException(), isNull);
      expect(find.text('ShopiQ'), findsOneWidget);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -250),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.ensureVisible(find.text('Sign In').first);
      await tester.pump();
    }
    await tester.tap(find.text('Sign In').first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Enter your email'), findsOneWidget);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.viewInsets = const FakeViewPadding(bottom: 310);
    await tester.pump();
    await tester.ensureVisible(find.text('Send OTP'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Send OTP').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
