import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaksha/src/app.dart';
import 'package:yaksha/src/features/auth/auth_repository.dart';
import 'package:yaksha/src/features/auth/phone_number.dart';

class FakeAuth implements AuthRepository {
  final _users = StreamController<AppUser?>.broadcast();
  AppUser? _user;
  String? requestedPhone;

  @override
  bool get isConfigured => true;
  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _user;
    yield* _users.stream;
  }

  @override
  AppUser? get currentUser => _user;
  @override
  Future<OtpRequestResult> requestOtp(String e164Phone, {int? resendToken}) async {
    requestedPhone = e164Phone;
    return OtpCodeSent('vid-1', null);
  }

  @override
  Future<void> verifyOtp(String verificationId, String code) async {
    if (code != '123456') throw const AuthException(AuthFailure.wrongCode);
    _user = const AppUser(uid: 'u1', phoneNumber: '+919999900001');
    _users.add(_user);
  }

  @override
  Future<String?> idToken() async => _user == null ? null : 'token';
  @override
  Future<void> signOut() async {
    _user = null;
    _users.add(null);
  }
}

Widget app(AuthRepository auth) => ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      child: const YakshaApp(),
    );

void main() {
  group('toIndianE164', () {
    test('accepts common formats', () {
      expect(toIndianE164('99999 00001'), '+919999900001');
      expect(toIndianE164('+91 99999-00001'), '+919999900001');
      expect(toIndianE164('919999900001'), '+919999900001');
      expect(toIndianE164('09999900001'), '+919999900001');
    });
    test('rejects invalid numbers', () {
      expect(toIndianE164(''), isNull);
      expect(toIndianE164('12345'), isNull);
      expect(toIndianE164('5999900001'), isNull); // must start 6-9
      expect(toIndianE164('99999000011'), isNull);
    });
  });

  testWidgets('unconfigured build shows notice and disables Send OTP', (tester) async {
    await tester.pumpWidget(app(const UnconfiguredAuthRepository()));
    await tester.pumpAndSettle();
    expect(find.text("Sign-in isn't set up for this build yet."), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byKey(const Key('sendOtpButton')));
    expect(button.onPressed, isNull);
  });

  testWidgets('phone -> OTP -> home flow', (tester) async {
    final auth = FakeAuth();
    await tester.pumpWidget(app(auth));
    await tester.pumpAndSettle();

    // Invalid number shows an error.
    await tester.enterText(find.byKey(const Key('phoneField')), '12345');
    await tester.tap(find.byKey(const Key('sendOtpButton')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('phoneField')), '99999 00001');
    await tester.tap(find.byKey(const Key('sendOtpButton')));
    await tester.pumpAndSettle();
    expect(auth.requestedPhone, '+919999900001');
    expect(find.text('We sent a 6-digit code to +91 99999 00001'), findsOneWidget);

    // Wrong code.
    await tester.enterText(find.byKey(const Key('otpField')), '000000');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(find.text('That code is wrong or has expired'), findsOneWidget);

    // Right code -> home.
    await tester.enterText(find.byKey(const Key('otpField')), '123456');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(find.text('Signed in as +91 99999 00001'), findsOneWidget);
  });
}
