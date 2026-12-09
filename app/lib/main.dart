import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app.dart';
import 'src/config/app_config.dart';
import 'src/features/auth/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AuthRepository auth = const UnconfiguredAuthRepository();
  final options = AppConfig.firebaseOptions;
  if (options != null) {
    await Firebase.initializeApp(options: options);
    auth = FirebaseAuthRepository(FirebaseAuth.instance);
  }

  runApp(ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(auth)],
    child: const YakshaApp(),
  ));
}
