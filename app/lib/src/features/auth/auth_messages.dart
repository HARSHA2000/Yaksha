import '../../l10n/app_localizations.dart';
import 'auth_repository.dart';

String authFailureMessage(AppLocalizations l, AuthFailure f) => switch (f) {
      AuthFailure.notConfigured => l.firebaseNotConfigured,
      AuthFailure.notAllowed => l.phoneSignInNotAllowed,
      AuthFailure.invalidPhone => l.phoneInvalid,
      AuthFailure.wrongCode => l.otpWrong,
      AuthFailure.tooManyRequests => l.tooManyRequests,
      AuthFailure.unknown => l.genericError,
    };
