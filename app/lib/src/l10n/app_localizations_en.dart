// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle =>
      'Enter your mobile number. We\'ll send you a one-time code.';

  @override
  String get phoneLabel => 'Mobile number';

  @override
  String get phonePrefix => '+91';

  @override
  String get phoneInvalid => 'Enter a valid 10-digit mobile number';

  @override
  String get sendOtp => 'Send OTP';

  @override
  String get otpTitle => 'Enter OTP';

  @override
  String otpSentTo(String phone) {
    return 'We sent a 6-digit code to $phone';
  }

  @override
  String get otpLabel => '6-digit code';

  @override
  String get otpInvalid => 'Enter the 6-digit code';

  @override
  String get otpWrong => 'That code is wrong or has expired';

  @override
  String get verify => 'Verify';

  @override
  String get changeNumber => 'Change number';

  @override
  String get firebaseNotConfigured =>
      'Sign-in isn\'t set up for this build yet.';

  @override
  String get phoneSignInNotAllowed =>
      'Phone sign-in isn\'t available for this number yet. Please contact support.';

  @override
  String get tooManyRequests => 'Too many attempts. Please try again later.';

  @override
  String get genericError => 'Something went wrong. Please try again.';

  @override
  String homeSignedInAs(String phone) {
    return 'Signed in as $phone';
  }

  @override
  String get serverStatus => 'Server';

  @override
  String get serverChecking => 'Checking…';

  @override
  String get serverVerified => 'Connected, sign-in verified';

  @override
  String get serverUnreachable => 'Can\'t reach the server';

  @override
  String get retry => 'Retry';

  @override
  String get signOut => 'Sign out';

  @override
  String envBadge(String env) {
    return '$env build';
  }
}
