import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthFlowException implements Exception {
  const AuthFlowException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();

  static final SupabaseClient _supabase = Supabase.instance.client;
  static const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static bool get isSignedIn => _supabase.auth.currentSession != null;

  static String _normalizeEmail(String email) => email.trim().toLowerCase();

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
      final response = await _supabase.auth.signUp(
        email: normalizedEmail,
        password: password,
        data: metadata,
      );
      if (response.user?.identities?.isEmpty ?? false) {
        // Supabase may return an existing user without identities when this
        // email has already started signup. If that user is still unconfirmed,
        // request a fresh signup OTP instead of blocking the citizen.
        try {
          await _supabase.auth.resend(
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
        await _supabase.auth.signOut();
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
      await _supabase.auth.signInWithPassword(
        email: _normalizeEmail(email),
        password: password,
      );
      if (_supabase.auth.currentSession == null) {
        throw const AuthFlowException(
          'Login did not create a secure session. Please try again.',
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
      await _supabase.auth.resetPasswordForEmail(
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
      await _supabase.auth.updateUser(UserAttributes(password: password));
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
      await _supabase.auth.signInWithOAuth(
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
      await _supabase.auth.resend(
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
      await _supabase.auth.verifyOTP(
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

    if (_supabase.auth.currentSession == null) {
      throw const AuthFlowException(
        'Email verification did not create a session. Request a new code.',
      );
    }

    // Profile synchronization is a separate retryable step. An API outage
    // must not cause the user to consume another OTP after successful verify.
  }

  static Future<Map<String, dynamic>> syncProfile({
    String? fullName,
    String? mobileNumber,
  }) async {
    final session = _supabase.auth.currentSession;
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

    try {
      final response = await http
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
              'Your account profile or citizen role is not ready yet. Retry account setup.',
            );
          }
          return decoded;
        }
        throw const AuthFlowException(
            'The server returned an invalid profile.');
      }

      if (response.statusCode == 401) {
        throw const AuthFlowException(
          'The server rejected your session. Please request a new email code.',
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
      throw AuthFlowException(message);
    } on AuthFlowException {
      rethrow;
    } catch (_) {
      throw const AuthFlowException(
        'Your email is verified, but CIVIC SENSE could not reach its server. Check your connection and retry.',
      );
    }
  }

  static Future<Map<String, dynamic>> getProfile() async {
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw const AuthFlowException('Your session has expired.');
    }
    if (_apiBaseUrl.trim().isEmpty) {
      throw const AuthFlowException('The API address is not configured.');
    }

    final uri = Uri.parse(
      '${_apiBaseUrl.replaceFirst(RegExp(r'/+$'), '')}/api/v1/me',
    );

    try {
      final response = await http.get(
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
      throw const AuthFlowException('Could not load your account profile.');
    } on AuthFlowException {
      rethrow;
    } catch (_) {
      throw const AuthFlowException(
          'Could not connect to the CIVIC SENSE server.');
    }
  }

  static Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } on AuthException {
      // Clear local session even if the network request to revoke it fails.
      rethrow;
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
    if (message.contains('expired')) {
      return 'This verification code has expired. Request a new code and try again.';
    }
    if (message.contains('invalid') ||
        message.contains('token has already been')) {
      return 'This verification code is invalid or has already been used. Request a new code and try again.';
    }
    if (message.contains('email') &&
        (message.contains('send') ||
            message.contains('smtp') ||
            message.contains('provider'))) {
      return 'Supabase could not send the email. Check the project’s Custom SMTP and sender configuration, then try again.';
    }
    if (message.contains('user already registered') ||
        message.contains('already registered')) {
      return 'An account already exists for this email. Log in instead.';
    }
    if (message.contains('network') ||
        message.contains('socket') ||
        message.contains('connection')) {
      return 'Could not connect to Supabase. Check your connection and try again.';
    }
    if (message.contains('invalid email') ||
        message.contains('email address is invalid')) {
      return 'Enter a valid email address.';
    }
    return 'Supabase could not complete the request (${error.code ?? error.statusCode ?? 'unknown error'}). Please try again.';
  }
}
