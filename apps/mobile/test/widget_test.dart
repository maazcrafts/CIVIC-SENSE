import 'package:civic_sense/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('signup validates each required field before making a request', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: CreateAccountScreen()),
    );

    await tester.ensureVisible(find.text('Continue with email'));
    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Enter a valid 10-digit Indian mobile number'),
        findsOneWidget);
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Use at least 8 characters'), findsOneWidget);
    expect(find.text('Confirm your password'), findsOneWidget);
    expect(find.byType(OtpVerificationScreen), findsNothing);
  });

  testWidgets('OTP entry renders six boxes and distributes a pasted code', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: OtpVerificationScreen(
          email: 'citizen@example.test',
          flow: AuthFlow.signup,
        ),
      ),
    );

    final inputs = find.byType(TextField);
    expect(inputs, findsNWidgets(6));

    await tester.enterText(inputs.first, '12345');
    await tester.tap(find.text('Verify and create account'));
    await tester.pump();
    expect(find.text('Enter the 6-digit code'), findsOneWidget);

    await tester.enterText(inputs.first, '123456');
    await tester.pump();

    final enteredCode = inputs.evaluate().map((element) {
      return (element.widget as TextField).controller!.text;
    }).join();
    expect(enteredCode, '123456');
  });

  testWidgets('login screen remains available with email and password fields', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });
}
