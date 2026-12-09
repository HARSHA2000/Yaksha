import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../config/app_config.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_repository.dart';
import '../auth/phone_number.dart';

/// Phase 0 placeholder home: shows who is signed in and whether the Go API
/// accepted the Firebase token. Real modules arrive in Phase 1.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final user = ref.watch(authStateProvider).value;
    final me = ref.watch(meProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: [
          IconButton(
            tooltip: l.signOut,
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (user != null)
            ListTile(
              leading: const Icon(Icons.person),
              title: Text(l.homeSignedInAs(formatIndianE164(user.phoneNumber ?? user.uid))),
            ),
          ListTile(
            leading: Icon(me.hasError ? Icons.cloud_off : Icons.cloud_done),
            title: Text(l.serverStatus),
            subtitle: Text(me.when(
              data: (_) => l.serverVerified,
              loading: () => l.serverChecking,
              error: (_, _) => l.serverUnreachable,
            )),
            trailing: me.hasError
                ? TextButton(onPressed: () => ref.invalidate(meProvider), child: Text(l.retry))
                : null,
          ),
          if (!AppConfig.isProd)
            ListTile(dense: true, title: Text(l.envBadge(AppConfig.env)), subtitle: const Text(AppConfig.apiBaseUrl)),
        ],
      ),
    );
  }
}
