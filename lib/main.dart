import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/storage/sqflite_desktop_init.dart';
import 'core/theme/app_theme.dart';
import 'data/services/api_client.dart';
import 'data/services/auth_service.dart';
import 'data/services/google_auth_service.dart';
import 'data/storage/local_storage.dart';
import 'presentation/observers/global_offline_observer.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/providers/auth_state_notifier.dart';
import 'presentation/routing/app_router.dart';
import 'presentation/widgets/global_offline_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ensureSqfliteReady();
  final prefs = await SharedPreferences.getInstance();
  final authNotifier = AuthStateNotifier();
  final apiClient = ApiClient();
  final googleAuth = GoogleAuthService();
  final storage = SharedPreferencesStorage(prefs);
  final authService = AuthService(
    apiClient,
    storage,
    clearGoogleSession: googleAuth.signOut,
  );
  final isLoggedIn = await authService.restoreSession();
  authNotifier.setLoggedIn(isLoggedIn);

  runApp(
    ProviderScope(
      observers: const [GlobalOfflineProviderObserver()],
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authStateNotifierProvider.overrideWithValue(authNotifier),
        apiClientProvider.overrideWithValue(apiClient),
        googleAuthServiceProvider.overrideWithValue(googleAuth),
        authServiceProvider.overrideWithValue(authService),
      ],
      child: const AnajakApp(),
    ),
  );
}

class AnajakApp extends ConsumerWidget {
  const AnajakApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(bakongSettingsProvider);
    final router = ref.watch(goRouterProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Anajak',
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) => GlobalOfflineShell(
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
