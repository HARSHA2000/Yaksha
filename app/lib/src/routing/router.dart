import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_repository.dart';
import '../features/auth/otp_screen.dart';
import '../features/auth/phone_screen.dart';
import '../features/home/home_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects whenever sign-in state changes.
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (context, state) {
      final signedIn = ref.read(authStateProvider).value != null;
      final loc = state.matchedLocation;
      final onAuthPage = loc == '/login' || loc == '/otp';
      if (!signedIn && !onAuthPage) return '/login';
      if (signedIn && onAuthPage) return '/home';
      if (loc == '/otp' && state.extra is! OtpArgs) return '/login';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const PhoneScreen()),
      GoRoute(path: '/otp', builder: (_, state) => OtpScreen(args: state.extra! as OtpArgs)),
      GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
