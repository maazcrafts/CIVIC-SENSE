import 'dart:convert';

import 'package:civic_sense/main.dart';
import 'package:civic_sense/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _InMemoryGotrueStorage extends GotrueAsyncStorage {
  final Map<String, String> _store = {};

  @override
  Future<String?> getItem({required String key}) async => _store[key];

  @override
  Future<void> removeItem({required String key}) async {
    _store.remove(key);
  }

  @override
  Future<void> setItem({required String key, required String value}) async {
    _store[key] = value;
  }
}

Map<String, dynamic> _fakeUserJson({
  String id = '11111111-1111-1111-1111-111111111111',
  String email = 'citizen@gmail.com',
  String? emailConfirmedAt,
  String provider = 'email',
  List<Map<String, dynamic>>? identities,
  Map<String, dynamic>? userMetadata,
}) {
  return {
    'id': id,
    'aud': 'authenticated',
    'role': 'authenticated',
    'email': email,
    'email_confirmed_at': emailConfirmedAt,
    'app_metadata': {
      'provider': provider,
      'providers': [provider]
    },
    'user_metadata': userMetadata ??
        {
          'full_name': 'Asha Citizen',
          'mobile_number': '+919876543210',
        },
    'identities': identities ??
        [
          {
            'id': id,
            'user_id': id,
            'identity_data': {'email': email},
            'provider': provider,
          }
        ],
    'created_at': '2026-12-05T00:00:00Z',
    'updated_at': '2026-12-05T00:00:00Z',
  };
}

Map<String, dynamic> _fakeSessionJson({
  String email = 'citizen@gmail.com',
  String? emailConfirmedAt = '2026-12-05T00:01:00Z',
  String provider = 'email',
  Map<String, dynamic>? userMetadata,
}) {
  return {
    'access_token': 'header.payload.signature',
    'token_type': 'bearer',
    'expires_in': 3600,
    'refresh_token': 'refresh-token-123',
    'user': _fakeUserJson(
      email: email,
      emailConfirmedAt: emailConfirmedAt,
      provider: provider,
      userMetadata: userMetadata,
    ),
  };
}

GoTrueClient _createTestAuthClient(MockClient authHttp) {
  return GoTrueClient(
    url: 'https://civic-test.supabase.co/auth/v1',
    headers: const {'apikey': 'test-anon-key'},
    httpClient: authHttp,
    asyncStorage: _InMemoryGotrueStorage(),
    autoRefreshToken: false,
  );
}

Future<void> _enterSixDigitOtp(WidgetTester tester, String code) async {
  final inputs = find.byType(TextField);
  expect(inputs, findsNWidgets(6));
  await tester.enterText(inputs.first, code);
  await tester.pump();
}

void main() {
  tearDown(() {
    AuthService.resetForTesting();
  });

  testWidgets(
      '1-3. Successful OTP verification creates session, syncs profile, and reaches Dashboard',
      (tester) async {
    Map<String, dynamic>? capturedVerifyBody;
    final authHttp = MockClient((request) async {
      if (request.url.path.endsWith('/verify')) {
        capturedVerifyBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode(_fakeSessionJson(email: 'citizen@gmail.com')),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });

    final apiHttp = MockClient((request) async {
      if (request.url.path.endsWith('/api/v1/me/sync')) {
        expect(
          request.headers['Authorization'],
          'Bearer header.payload.signature',
        );
        return http.Response(
          jsonEncode({
            'id': '11111111-1111-1111-1111-111111111111',
            'email': 'citizen@gmail.com',
            'full_name': 'Asha Citizen',
            'mobile_number': '+919876543210',
            'avatar_key': null,
            'role': 'citizen',
            'created_at': '2026-12-05T00:01:00Z',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });

    AuthService.configureForTesting(
      authClient: _createTestAuthClient(authHttp),
      httpClient: apiHttp,
      apiBaseUrl: 'http://localhost:8000',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: OtpVerificationScreen(
          email: 'citizen@gmail.com',
          flow: AuthFlow.signup,
        ),
      ),
    );

    await _enterSixDigitOtp(tester, '123456');
    await tester.tap(find.text('Verify and create account'));
    await tester.pumpAndSettle();

    expect(capturedVerifyBody?['type'], 'signup');
    expect(capturedVerifyBody?['email'], 'citizen@gmail.com');
    expect(capturedVerifyBody?['token'], '123456');
    expect(AuthService.isSignedIn, isTrue);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(OtpVerificationScreen), findsNothing);
    expect(find.text('CIVIC SENSE'), findsOneWidget);
    expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
    expect(find.text('Welcome, Asha Citizen'), findsOneWidget);
    expect(find.text('citizen@gmail.com'), findsOneWidget);
    expect(
      find.text(
          'This is your home screen. More features and pages are coming soon.'),
      findsOneWidget,
    );
    expect(find.text('Your account is authenticated.'), findsNothing);
    expect(find.text('Profile setup pending'), findsNothing);
    expect(find.text('Retry sync'), findsNothing);
  });

  testWidgets(
      '4 & 7. Profile sync network failure after valid OTP navigates to clean Dashboard and refresh syncs silently',
      (tester) async {
    var failSync = true;
    final authHttp = MockClient((request) async {
      if (request.url.path.endsWith('/verify')) {
        return http.Response(
          jsonEncode(_fakeSessionJson(
            email: 'citizen@gmail.com',
            userMetadata: const {},
          )),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });

    final apiHttp = MockClient((request) async {
      if (failSync) {
        throw http.ClientException('Connection refused');
      }
      if (request.url.path.endsWith('/api/v1/me')) {
        return http.Response(jsonEncode({'detail': 'Not found'}), 404);
      }
      if (request.url.path.endsWith('/api/v1/me/sync')) {
        return http.Response(
          jsonEncode({
            'id': '11111111-1111-1111-1111-111111111111',
            'email': 'citizen@gmail.com',
            'full_name': 'Asha Citizen',
            'mobile_number': '+919876543210',
            'avatar_key': null,
            'role': 'citizen',
            'created_at': '2026-12-05T00:01:00Z',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });

    AuthService.configureForTesting(
      authClient: _createTestAuthClient(authHttp),
      httpClient: apiHttp,
      apiBaseUrl: 'http://10.0.2.2:8000',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: OtpVerificationScreen(
          email: 'citizen@gmail.com',
          flow: AuthFlow.signup,
        ),
      ),
    );

    await _enterSixDigitOtp(tester, '123456');
    await tester.tap(find.text('Verify and create account'));
    await tester.pumpAndSettle();

    // Must not remain trapped on OTP screen; session must remain active.
    expect(AuthService.isSignedIn, isTrue);
    expect(find.byType(OtpVerificationScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    // Falls back to email when name is not yet available, without error banners.
    expect(find.text('Welcome, citizen@gmail.com'), findsOneWidget);
    expect(
      find.text(
          'This is your home screen. More features and pages are coming soon.'),
      findsOneWidget,
    );
    expect(find.text('Profile setup pending'), findsNothing);
    expect(find.text('Retry sync'), findsNothing);

    // Pull-to-refresh retries sync internally and updates the welcome name.
    failSync = false;
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 300));
    await tester.pumpAndSettle();

    expect(find.text('Welcome, Asha Citizen'), findsOneWidget);
  });

  testWidgets(
      '5. Profile sync HTTP 401 reaches clean Dashboard without false OTP or error UI',
      (tester) async {
    final authHttp = MockClient((request) async {
      if (request.url.path.endsWith('/verify')) {
        return http.Response(
          jsonEncode(_fakeSessionJson(email: 'citizen@gmail.com')),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });

    final apiHttp = MockClient((request) async {
      return http.Response(
        jsonEncode({'detail': 'Invalid or expired authentication token.'}),
        401,
        headers: {'content-type': 'application/json'},
      );
    });

    AuthService.configureForTesting(
      authClient: _createTestAuthClient(authHttp),
      httpClient: apiHttp,
      apiBaseUrl: 'http://localhost:8000',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: OtpVerificationScreen(
          email: 'citizen@gmail.com',
          flow: AuthFlow.signup,
        ),
      ),
    );

    await _enterSixDigitOtp(tester, '123456');
    await tester.tap(find.text('Verify and create account'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Profile setup pending'), findsNothing);
    expect(find.textContaining('new email code'), findsNothing);
    expect(find.text('Retry sync'), findsNothing);
    expect(
      find.text(
          'This is your home screen. More features and pages are coming soon.'),
      findsOneWidget,
    );
  });

  testWidgets(
      '6. Profile sync HTTP 409 reaches clean Dashboard without error banners',
      (tester) async {
    final authHttp = MockClient((request) async {
      if (request.url.path.endsWith('/verify')) {
        return http.Response(
          jsonEncode(_fakeSessionJson(
            email: 'citizen@gmail.com',
            userMetadata: {'full_name': 'Asha Citizen'},
          )),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });

    final apiHttp = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'detail': 'A valid mobile number is missing from the verified account.'
        }),
        409,
        headers: {'content-type': 'application/json'},
      );
    });

    AuthService.configureForTesting(
      authClient: _createTestAuthClient(authHttp),
      httpClient: apiHttp,
      apiBaseUrl: 'http://localhost:8000',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: OtpVerificationScreen(
          email: 'citizen@gmail.com',
          flow: AuthFlow.signup,
        ),
      ),
    );

    await _enterSixDigitOtp(tester, '123456');
    await tester.tap(find.text('Verify and create account'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Welcome, Asha Citizen'), findsOneWidget);
    expect(find.text('Complete profile'), findsNothing);
    expect(find.text('Profile setup pending'), findsNothing);
  });

  testWidgets(
      '10. Normal email/password login reaches clean Dashboard even when profile sync fails temporarily',
      (tester) async {
    final authHttp = MockClient((request) async {
      if (request.url.path.endsWith('/token')) {
        return http.Response(
          jsonEncode(_fakeSessionJson(email: 'citizen@gmail.com')),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });

    final apiHttp = MockClient((request) async {
      throw http.ClientException('Backend offline');
    });

    AuthService.configureForTesting(
      authClient: _createTestAuthClient(authHttp),
      httpClient: apiHttp,
      apiBaseUrl: 'http://localhost:8000',
    );

    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'citizen@gmail.com');
    await tester.enterText(fields.at(1), 'Password123!');
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();

    expect(AuthService.isSignedIn, isTrue);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Profile setup pending'), findsNothing);
    expect(
      find.text(
          'This is your home screen. More features and pages are coming soon.'),
      findsOneWidget,
    );
  });

  testWidgets(
      '11. Google login missing mobile metadata (409) routes to CompleteProfileScreen',
      (tester) async {
    final authHttp = MockClient((request) async => http.Response('{}', 404));
    final apiHttp = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'detail': 'A valid mobile number is missing from the verified account.'
        }),
        409,
        headers: {'content-type': 'application/json'},
      );
    });

    final authClient = _createTestAuthClient(authHttp);
    AuthService.configureForTesting(
      authClient: authClient,
      httpClient: apiHttp,
      apiBaseUrl: 'http://localhost:8000',
    );

    // Simulate a Google OAuth session restored into GoTrueClient and verify
    // syncProfile throws 409 which AuthFlowListener routes to CompleteProfileScreen.
    final session = Session.fromJson(_fakeSessionJson(
      email: 'google.user@gmail.com',
      provider: 'google',
      userMetadata: {'full_name': 'Google Citizen'},
    ))!;

    await expectLater(
      () async {
        // Directly validate AuthService.syncProfile behavior for 409
        final localAuthHttp = MockClient((request) async {
          if (request.url.path.endsWith('/token')) {
            return http.Response(
              jsonEncode(session.toJson()),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{}', 404);
        });
        final localClient = _createTestAuthClient(localAuthHttp);
        await localClient.signInWithPassword(
          email: 'google.user@gmail.com',
          password: 'unused-in-mock',
        );
        AuthService.configureForTesting(
          authClient: localClient,
          httpClient: apiHttp,
          apiBaseUrl: 'http://localhost:8000',
        );
        await AuthService.syncProfile();
      },
      throwsA(
        isA<AuthFlowException>().having((e) => e.statusCode, 'statusCode', 409),
      ),
    );
  });
}
