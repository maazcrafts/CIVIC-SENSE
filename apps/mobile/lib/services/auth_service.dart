import 'dart:convert';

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

    try {
      final response = await _supabase.auth.signUp(
        email: normalizedEmail,
        password: password,
        data: metadata,
      );
      if (response.session != null) {
        // Email confirmation may be disabled in a development project. The
        // caller will still synchronize the profile before entering the app.
        return;
      }
      if (response.user == null) {
        throw const AuthFlowException(
          'Account creation did not complete. Please try again.',
        );
      }
    } on AuthFlowException {
      rethrow;
    } on AuthException catch (error) {
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (_) {
      throw const AuthFlowException(
        'We could not create your account. Check your connection and try again.',
      );
    }
  }

  static Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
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
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (_) {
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

  static Future<void> requestLoginOtp({required String email}) async {
    try {
      await _supabase.auth.signInWithOtp(
        email: _normalizeEmail(email),
        shouldCreateUser: false,
      );
    } on AuthException catch (error) {
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (_) {
      throw const AuthFlowException(
        'We could not send the verification code. Check your connection and try again.',
      );
    }
  }

  static Future<void> resendSignupOtp({
    required String email,
  }) async {
    try {
      await _supabase.auth.resend(
        type: OtpType.signup,
        email: _normalizeEmail(email),
      );
    } on AuthException catch (error) {
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (_) {
      throw const AuthFlowException(
        'We could not resend the verification code. Please try again.',
      );
    }
  }

  static Future<void> resendLoginOtp({required String email}) {
    return requestLoginOtp(email: email);
  }

  static Future<void> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    try {
      await _supabase.auth.verifyOTP(
        type: OtpType.signup,
        email: _normalizeEmail(email),
        token: token.trim(),
      );
    } on AuthException catch (error) {
      throw AuthFlowException(_friendlyAuthError(error));
    } catch (_) {
      throw const AuthFlowException(
        'The code could not be verified. Check it and try again.',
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
      throw const AuthFlowException('Your session has expired. Please log in again.');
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
        if (decoded is Map<String, dynamic>) return decoded;
        throw const AuthFlowException('The server returned an invalid profile.');
      }

      if (response.statusCode == 401) {
        throw const AuthFlowException(
          'The server rejected your session. Please request a new email code.',
        );
      }

      String message = 'Your account is verified, but profile setup did not finish.';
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
      throw const AuthFlowException('Could not connect to the CIVIC SENSE server.');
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
    if (message.contains('invalid') || message.contains('expired')) {
      return 'The verification code or link is invalid or expired.';
    }
    return 'We could not complete that request. Check the email address and try again.';
  }
}
