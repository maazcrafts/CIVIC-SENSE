import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthFlowException implements Exception {
  const AuthFlowException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();

  static GoTrueClient? _testAuth;
  static http.Client? _testHttpClient;
  static String? _testApiBaseUrl;

  static GoTrueClient get _auth => _testAuth ?? Supabase.instance.client.auth;
  static GoTrueClient? get _safeAuth {
    if (_testAuth != null) return _testAuth;
    try {
      return Supabase.instance.client.auth;
    } catch (_) {
      return null;
    }
  }
  static http.Client get _httpClient => _testHttpClient ?? http.Client();
  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String get _apiBaseUrl => _testApiBaseUrl ?? _envApiBaseUrl;

  @visibleForTesting
  static void configureForTesting({
    GoTrueClient? authClient,
    http.Client? httpClient,
    String? apiBaseUrl,
  }) {
    _testAuth = authClient;
    _testHttpClient = httpClient;
    _testApiBaseUrl = apiBaseUrl;
  }

  @visibleForTesting
  static void resetForTesting() {
    _testAuth = null;
    _testHttpClient = null;
    _testApiBaseUrl = null;
  }

  static bool get isSignedIn {
    final session = _auth.currentSession;
    if (session == null) return false;
    final confirmedAt = session.user.emailConfirmedAt;
    return confirmedAt != null && confirmedAt.isNotEmpty;
  }

  static String? get currentUserEmail => _safeAuth?.currentSession?.user.email;

  static String? get currentUserDisplayName {
    final metadata = _safeAuth?.currentSession?.user.userMetadata;
    final raw = metadata?['full_name'] ?? metadata?['name'];
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return null;
  }

  static String _normalizeEmail(String email) => email.trim().toLowerCase();

  static Future<void> _clearLocalSessionSafely() async {
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      // Best-effort local cleanup; never mask the primary auth error.
    }
  }

  static String _safeDiagnostic(String value) => value
      .replaceAll(
          RegExp(r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}',
              caseSensitive: false),
          '[email]')
      .replaceAll(RegExp(r'https?://\S+', caseSensitive: false), '[url]')
      .replaceAll(
          RegExp(r'\b(?:eyJ[A-Za-z0-9_-]+\.){2}[A-Za-z0-9_-]+\b'), '[token]')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static void _logAuthFailure(String prefix, String stage, Object error,
      {String? statusCode,
      String? code,
      Iterable<String> sensitiveValues = const []}) {
    final details = error is AuthException ? error.message : error.toString();
    var safeMessage = _safeDiagnostic(details);
    for (final value in sensitiveValues.where((value) => value.isNotEmpty)) {
      safeMessage = safeMessage.replaceAll(value, '[redacted]');
    }
    debugPrint('$prefix stage=$stage type=${error.runtimeType} '
        'status=${statusCode ?? (error is AuthException ? error.statusCode : null) ?? 'none'} '
        'code=${code ?? (error is AuthException ? error.code : null) ?? 'none'} '
        'message="$safeMessage"');
  }

  static Future<void> requestSignupOtp({
    required String fullName,
    required String mobileNumber,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final metadata = <String, dynamic>{
      'full_name': fullName.trim(),
      'mobile_number': mobileNumber,
    };

    var stage = 'request';
    try {
      final response = await _auth.signUp(
        email: normalizedEmail,
        password: password,
        data: metadata,
      );
      if (response.user?.identities?.isEmpty ?? false) {
        // Supabase may return an existing user without identities when this
        // email has already started signup. If that user is still unconfirmed,
        // request a fresh signup OTP instead of blocking the citizen.
        try {
          await _auth.resend(
            type: OtpType.signup,
            email: normalizedEmail,
          );
          return;
        } on AuthException catch (resendError) {
          _logAuthFailure(
            '[AUTH_SIGNUP_RESEND]',
            'existing_signup',
            resendError,
            sensitiveValues: [fullName, mobileNumber, email, password],
          );
          final message = resendError.message.toLowerCase();
          if (message.contains('already confirmed') ||
              message.contains('user is confirmed') ||
              message.contains('email confirmed')) {
            throw const AuthFlowException(
              'This email is already verified. Log in with your existing password.',
            );
          }
          throw AuthFlowException(_friendlyAuthError(resendError));
        }
      }
      if (response.session != null) {
        // A signup session means email confirmation is disabled. Never let
        // this flow enter the authenticated app without completing OTP.
        await _clearLocalSessionSafely();
        throw const AuthFlowException(
          'Email confirmation is disabled for this Supabase project. Enable it to require verification before sign-in.',
        );
      }
      if (response.user == null) {
        throw const AuthFlowException(
          'Account creation did not complete. Please try again.',
        );
      }
    } on AuthFlowException {
      rethrow;
    } on AuthException catch (error) {
      _logAuthFailure('[AUTH_SIGNUP]', stage, error,
          sensitiveValues: [fullName, mobileNumber, email, password]);
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (error) {
      _logAuthFailure('[AUTH_SIGNUP]', stage, error,
          sensitiveValues: [fullName, mobileNumber, email, password]);
      throw const AuthFlowException(
        'We could not reach Supabase to create your account. Check your connection and try again.',
      );
    }
  }

  static Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    var stage = 'request';
    try {
      await _auth.signInWithPassword(
        email: _normalizeEmail(email),
        password: password,
      );
      final session = _auth.currentSession;
      if (session == null) {
        throw const AuthFlowException(
          'Login did not create a secure session. Please try again.',
        );
      }
      final confirmedAt = session.user.emailConfirmedAt;
      if (confirmedAt == null || confirmedAt.isEmpty) {
        await _clearLocalSessionSafely();
        throw const AuthFlowException(
          'Verify your email address using the code we sent, then log in.',
        );
      }
    } on AuthFlowException {
      rethrow;
    } on AuthException catch (error) {
      _logAuthFailure('[AUTH_SIGNIN]', stage, error,
          sensitiveValues: [email, password]);
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (error) {
      _logAuthFailure('[AUTH_SIGNIN]', stage, error,
          sensitiveValues: [email, password]);
      throw const AuthFlowException(
        'We could not log you in. Check your connection and try again.',
      );
    }
  }

  static Future<void> requestPasswordReset({required String email}) async {
    try {
      await _auth.resetPasswordForEmail(
        _normalizeEmail(email),
        redirectTo: 'civicsense://reset-password/',
      );
    } on AuthException catch (error) {
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (_) {
      throw const AuthFlowException(
        'We could not send the password reset email. Please try again.',
      );
    }
  }

  static Future<void> updatePassword({required String password}) async {
    try {
      await _auth.updateUser(UserAttributes(password: password));
    } on AuthException catch (error) {
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (_) {
      throw const AuthFlowException(
        'We could not update your password. Please try again.',
      );
    }
  }

  static Future<void> signInWithGoogle() async {
    try {
      await _auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'civicsense://login-callback/',
      );
    } on AuthException catch (error) {
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (_) {
      throw const AuthFlowException(
        'Google sign-in could not be started. Please try again.',
      );
    }
  }

  static Future<void> resendSignupOtp({
    required String email,
  }) async {
    const stage = 'resend';
    try {
      await _auth.resend(
        type: OtpType.signup,
        email: _normalizeEmail(email),
      );
    } on AuthException catch (error) {
      _logAuthFailure('[AUTH_OTP_RESEND]', stage, error,
          sensitiveValues: [email]);
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (error) {
      _logAuthFailure('[AUTH_OTP_RESEND]', stage, error,
          sensitiveValues: [email]);
      throw const AuthFlowException(
        'We could not resend the verification code. Please try again.',
      );
    }
  }

  static Future<void> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    const stage = 'verify';
    if (!RegExp(r'^[0-9]{6}$').hasMatch(token.trim())) {
      throw const AuthFlowException('Enter the 6-digit verification code.');
    }
    try {
      await _auth.verifyOTP(
        type: OtpType.signup,
        email: _normalizeEmail(email),
        token: token.trim(),
      );
    } on AuthException catch (error) {
      _logAuthFailure('[AUTH_OTP_VERIFY]', stage, error,
          sensitiveValues: [email, token]);
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (error) {
      _logAuthFailure('[AUTH_OTP_VERIFY]', stage, error,
          sensitiveValues: [email, token]);
      throw const AuthFlowException(
        'We could not reach Supabase to verify the code. Check your connection and try again.',
      );
    }

    final session = _auth.currentSession;
    if (session == null) {
      throw const AuthFlowException(
        'Email verification did not create a session. Request a new code.',
      );
    }
    final confirmedAt = session.user.emailConfirmedAt;
    if (confirmedAt == null || confirmedAt.isEmpty) {
      throw const AuthFlowException(
        'Email address is not verified yet. Enter the 6-digit verification code.',
      );
    }

    // Profile synchronization is a separate retryable step. An API outage
    // must not cause the user to consume another OTP after successful verify.
  }

  static Future<Map<String, dynamic>> syncProfile({
    String? fullName,
    String? mobileNumber,
  }) async {
    final session = _auth.currentSession;
    if (session == null) {
      throw const AuthFlowException(
          'Your session has expired. Please log in again.');
    }
    if (_apiBaseUrl.trim().isEmpty) {
      throw const AuthFlowException(
        'The API address is not configured. Set API_BASE_URL and restart the app.',
      );
    }

    final uri = Uri.parse(
      '${_apiBaseUrl.replaceFirst(RegExp(r'/+$'), '')}/api/v1/me/sync',
    );

    final client = _httpClient;
    final ownsClient = _testHttpClient == null;
    try {
      final response = await client
          .post(
            uri,
            headers: {
              'Authorization': 'Bearer ${session.accessToken}',
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(<String, dynamic>{
              if (fullName != null) 'full_name': fullName.trim(),
              if (mobileNumber != null) 'mobile_number': mobileNumber.trim(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          if (decoded['role'] != 'citizen') {
            throw const AuthFlowException(
              'Your account profile or citizen role is not ready yet. Retry profile setup.',
            );
          }
          return decoded;
        }
        throw const AuthFlowException(
            'The server returned an invalid profile.');
      }

      if (response.statusCode == 401) {
        _logAuthFailure(
          '[AUTH_PROFILE_SYNC]',
          'sync',
          'HTTP 401',
          statusCode: '401',
        );
        throw const AuthFlowException(
          'The server could not verify your session. Retry profile setup or log in again.',
          statusCode: 401,
        );
      }

      String message =
          'Your account is verified, but profile setup did not finish.';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['detail'] is String) {
          message = decoded['detail'] as String;
        }
      } catch (_) {
        // Keep the safe fallback message for non-JSON server responses.
      }
      _logAuthFailure(
        '[AUTH_PROFILE_SYNC]',
        'sync',
        message,
        statusCode: '${response.statusCode}',
        sensitiveValues: [fullName ?? '', mobileNumber ?? ''],
      );
      throw AuthFlowException(message, statusCode: response.statusCode);
    } on AuthFlowException {
      rethrow;
    } catch (error) {
      _logAuthFailure(
        '[AUTH_PROFILE_SYNC]',
        'sync',
        error,
        sensitiveValues: [fullName ?? '', mobileNumber ?? ''],
      );
      throw const AuthFlowException(
        'Your email is verified, but CIVIC SENSE could not reach its server. Check your connection and retry.',
      );
    } finally {
      if (ownsClient) client.close();
    }
  }

  static Future<Map<String, dynamic>> getProfile() async {
    final session = _auth.currentSession;
    if (session == null) {
      throw const AuthFlowException('Your session has expired.');
    }
    if (_apiBaseUrl.trim().isEmpty) {
      throw const AuthFlowException('The API address is not configured.');
    }

    final uri = Uri.parse(
      '${_apiBaseUrl.replaceFirst(RegExp(r'/+$'), '')}/api/v1/me',
    );

    final client = _httpClient;
    final ownsClient = _testHttpClient == null;
    try {
      final response = await client.get(
        uri,
        headers: {
          'Authorization': 'Bearer ${session.accessToken}',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) return decoded;
      }
      _logAuthFailure(
        '[AUTH_PROFILE_GET]',
        'get',
        'HTTP ${response.statusCode}',
        statusCode: '${response.statusCode}',
      );
      throw AuthFlowException(
        'Could not load your account profile.',
        statusCode: response.statusCode,
      );
    } on AuthFlowException {
      rethrow;
    } catch (error) {
      _logAuthFailure('[AUTH_PROFILE_GET]', 'get', error);
      throw const AuthFlowException(
          'Could not connect to the CIVIC SENSE server.');
    } finally {
      if (ownsClient) client.close();
    }
  }

  static Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Clear local session even if the network request to revoke it fails.
      await _clearLocalSessionSafely();
    }
  }

  static String _friendlyAuthError(AuthException error) {
    final message = error.message.toLowerCase();
    if (error.statusCode == '429' ||
        message.contains('rate limit') ||
        message.contains('too many')) {
      return 'Too many attempts. Wait a little before trying again.';
    }
    if (message.contains('invalid login credentials')) {
      return 'The email address or password is incorrect.';
    }
    if (message.contains('email not confirmed')) {
      return 'Verify your email address using the code we sent, then log in.';
    }
    if (message.contains('already registered') ||
        message.contains('user already registered')) {
      return 'An account already exists for this email. Log in instead.';
    }
    if (message.contains('password should be') ||
        message.contains('weak password')) {
      return 'Choose a stronger password with at least 8 characters.';
    }
    if (message.contains('invalid email') ||
        message.contains('email address is invalid') ||
        message.contains('unable to validate email')) {
      return 'Enter a valid email address.';
    }
    if (message.contains('expired')) {
      return 'This verification code has expired. Request a new code and try again.';
    }
    if ((message.contains('token') ||
            message.contains('otp') ||
            message.contains('code')) &&
        (message.contains('invalid') ||
            message.contains('already been') ||
            message.contains('not found'))) {
      return 'This verification code is invalid or has already been used. Request a new code and try again.';
    }
    if (message.contains('email') &&
        (message.contains('send') ||
            message.contains('smtp') ||
            message.contains('provider'))) {
      final detail = _safeDiagnostic(error.message);
      return 'Supabase could not send the email ($detail). Check the project’s Custom SMTP and sender configuration, then try again.';
    }
    if (message.contains('network') ||
        message.contains('socket') ||
        message.contains('connection')) {
      return 'Could not connect to Supabase. Check your connection and try again.';
    }
    final detail = _safeDiagnostic(error.message);
    final code = error.code ?? error.statusCode ?? 'unknown error';
    if (detail.isNotEmpty) {
      return '$detail ($code).';
    }
    return 'Supabase could not complete the request ($code). Please try again.';
  }
}
