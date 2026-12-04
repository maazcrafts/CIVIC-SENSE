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

  testWidgets('OTP entry accepts only six digits and remains manually editable',
      (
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

    final input = find.byType(TextFormField);
    expect(input, findsOneWidget);
    await tester.enterText(input, '12345');
    await tester.tap(find.text('Verify and create account'));
    await tester.pump();
    expect(find.text('Enter the 6-digit code'), findsOneWidget);

    await tester.enterText(input, '1234567');
    await tester.pump();
    expect(
      tester.widget<TextFormField>(input).controller!.text,
      '123456',
    );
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
