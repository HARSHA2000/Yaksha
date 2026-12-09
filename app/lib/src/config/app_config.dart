import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Build-time configuration, read from `--dart-define-from-file` files:
/// - `brand/<brand>/brand.json`  white-label values (also read by Gradle)
/// - `config/env.<env>.json`     environment (API URL)
/// - `config/firebase.<env>.json` Firebase app values (git-ignored)
class AppConfig {
  const AppConfig._();

  // Brand (white-label).
  static const brandId = String.fromEnvironment('BRAND_ID', defaultValue: 'yaksha');
  static const appName = String.fromEnvironment('APP_NAME', defaultValue: 'Yaksha');
  static const _seedColor = int.fromEnvironment('BRAND_SEED_COLOR', defaultValue: 0xFF1F6F5C);
  static const supportEmail = String.fromEnvironment('SUPPORT_EMAIL');
  static const privacyPolicyUrl = String.fromEnvironment('PRIVACY_POLICY_URL');

  static Color get seedColor => const Color(_seedColor);

  // Environment.
  static const env = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8080');
  static bool get isProd => env == 'prod';

  // Firebase (phone OTP only; all data lives behind the Go API).
  static const _fbProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _fbSenderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const _fbAndroidApiKey = String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
  static const _fbAndroidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const _fbIosApiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const _fbIosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const _fbIosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');

  /// Firebase options for the current platform, or null if this build has no
  /// Firebase config (the app then shows "sign-in not set up" instead of crashing).
  static FirebaseOptions? get firebaseOptions {
    if (kIsWeb || _fbProjectId.isEmpty || _fbSenderId.isEmpty) return null;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        if (_fbAndroidApiKey.isEmpty || _fbAndroidAppId.isEmpty) return null;
        return const FirebaseOptions(
          apiKey: _fbAndroidApiKey,
          appId: _fbAndroidAppId,
          messagingSenderId: _fbSenderId,
          projectId: _fbProjectId,
        );
      case TargetPlatform.iOS:
        if (_fbIosApiKey.isEmpty || _fbIosAppId.isEmpty) return null;
        return const FirebaseOptions(
          apiKey: _fbIosApiKey,
          appId: _fbIosAppId,
          messagingSenderId: _fbSenderId,
          projectId: _fbProjectId,
          iosBundleId: _fbIosBundleId,
        );
      default:
        return null;
    }
  }
}
