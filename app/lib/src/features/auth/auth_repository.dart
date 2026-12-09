import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The signed-in user, as far as the app needs it.
class AppUser {
  const AppUser({required this.uid, required this.phoneNumber});
  final String uid;
  final String? phoneNumber;
}

/// Why a sign-in step failed. Screens map these to localised messages.
enum AuthFailure { notConfigured, notAllowed, invalidPhone, wrongCode, tooManyRequests, unknown }

class AuthException implements Exception {
  const AuthException(this.failure);
  final AuthFailure failure;
  @override
  String toString() => 'AuthException($failure)';
}

/// Result of asking for an OTP: either a code was sent (enter it on the next
/// screen) or Android verified the number automatically and the user is signed in.
sealed class OtpRequestResult {}

class OtpCodeSent extends OtpRequestResult {
  OtpCodeSent(this.verificationId, this.resendToken);
  final String verificationId;
  final int? resendToken;
}

class OtpAutoVerified extends OtpRequestResult {}

/// Phone-OTP sign-in. Firebase is used for this only; the Go API verifies the
/// Firebase ID token on every request.
abstract class AuthRepository {
  bool get isConfigured;
  Stream<AppUser?> authStateChanges();
  AppUser? get currentUser;
  Future<OtpRequestResult> requestOtp(String e164Phone, {int? resendToken});
  Future<void> verifyOtp(String verificationId, String code);
  Future<String?> idToken();
  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);
  final FirebaseAuth _auth;

  @override
  bool get isConfigured => true;

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(_toAppUser);

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  @override
  Future<OtpRequestResult> requestOtp(String e164Phone, {int? resendToken}) {
    final completer = Completer<OtpRequestResult>();
    _auth.verifyPhoneNumber(
      phoneNumber: e164Phone,
      forceResendingToken: resendToken,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) async {
        // Android instant verification / auto-retrieval.
        try {
          await _auth.signInWithCredential(credential);
          if (!completer.isCompleted) completer.complete(OtpAutoVerified());
        } on FirebaseAuthException catch (e) {
          if (!completer.isCompleted) completer.completeError(_map(e));
        }
      },
      verificationFailed: (e) {
        if (!completer.isCompleted) completer.completeError(_map(e));
      },
      codeSent: (verificationId, token) {
        if (!completer.isCompleted) completer.complete(OtpCodeSent(verificationId, token));
      },
      codeAutoRetrievalTimeout: (_) {},
    );
    return completer.future;
  }

  @override
  Future<void> verifyOtp(String verificationId, String code) async {
    try {
      final credential = PhoneAuthProvider.credential(verificationId: verificationId, smsCode: code);
      await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw _map(e);
    }
  }

  @override
  Future<String?> idToken() async => _auth.currentUser?.getIdToken();

  @override
  Future<void> signOut() => _auth.signOut();

  static AppUser? _toAppUser(User? u) => u == null ? null : AppUser(uid: u.uid, phoneNumber: u.phoneNumber);

  static AuthException _map(FirebaseAuthException e) {
    // Log the code only (never the phone number) so setup problems show in logcat.
    debugPrint('FirebaseAuth failure: ${e.code}');
    return AuthException(switch (e.code) {
      'invalid-phone-number' => AuthFailure.invalidPhone,
      'invalid-verification-code' || 'session-expired' || 'invalid-verification-id' => AuthFailure.wrongCode,
      'too-many-requests' || 'quota-exceeded' => AuthFailure.tooManyRequests,
      // Phone provider off, or the number's country not allowed by the SMS region policy.
      'operation-not-allowed' => AuthFailure.notAllowed,
      _ => AuthFailure.unknown,
    });
  }
}

/// Used when the build has no Firebase config: never signed in, every action fails clearly.
class UnconfiguredAuthRepository implements AuthRepository {
  const UnconfiguredAuthRepository();
  @override
  bool get isConfigured => false;
  @override
  Stream<AppUser?> authStateChanges() => Stream.value(null);
  @override
  AppUser? get currentUser => null;
  @override
  Future<OtpRequestResult> requestOtp(String e164Phone, {int? resendToken}) =>
      Future.error(const AuthException(AuthFailure.notConfigured));
  @override
  Future<void> verifyOtp(String verificationId, String code) =>
      Future.error(const AuthException(AuthFailure.notConfigured));
  @override
  Future<String?> idToken() async => null;
  @override
  Future<void> signOut() async {}
}

/// Overridden in main.dart with the real implementation once Firebase is initialised.
final authRepositoryProvider = Provider<AuthRepository>((ref) => const UnconfiguredAuthRepository());

final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);
