import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/home/home_shell.dart';
import '../features/tasbih/tasbih_screen.dart';
import '../features/tasbih/tasbih_list_screen.dart';
import '../features/asma/asma_screen.dart';
import '../features/quran/quran_screen.dart';
import '../features/quran/juz_reader_screen.dart';
import '../features/namaz/namaz_guide_screen.dart';
import '../features/hadith/hadith_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/manual_times_screen.dart';
import '../features/auth/auth_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/app_blocking/app_blocking_manager.dart';
import '../features/family/family_screen.dart';
import '../features/settings/family_dashboard_screen.dart';
import '../features/settings/family_login_screen.dart';
import '../features/compass/compass_screen.dart';
import '../features/paywall/paywall_screen.dart';
import '../data/repositories/auth_repository.dart';
import '../data/local/preferences.dart';
import '../features/force_update/force_update_provider.dart';
import '../features/force_update/force_update_screen.dart';
import '../features/memorize/memorize_list_screen.dart';
import '../features/memorize/memorize_player_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final prefs = ref.watch(appPreferencesProvider);
  final forceUpdateAsync = ref.watch(forceUpdateProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isUpdateRequired = forceUpdateAsync.value ?? false;

      final path = state.uri.path;
      
      // If update is required, lock them to force update screen
      if (isUpdateRequired) {
        if (path != '/force-update') return '/force-update';
        return null;
      }
      
      // If they are on force-update but don't need to be, send home
      if (path == '/force-update') return '/';
      if (!prefs.onboardingDone) {
        // Always allow onboarding and paywall
        if (path == '/onboarding' || path == '/paywall') return null;

        // Whitelist interactive preview routes
        final previewRoutes = [
          '/quran',
          '/hadith',
          '/tasbih',
          '/app-blocking',
          '/qibla',
          '/asma',
          '/namaz',
        ];

        bool isPreview = false;
        for (final r in previewRoutes) {
          if (path.startsWith(r)) {
            isPreview = true;
            break;
          }
        }

        if (!isPreview) {
          return '/onboarding';
        }
        return null;
      }
      
      // If onboarding is done but we are at onboarding screen, go home
      if (path == '/onboarding') return '/';
      
      return null;
    },
    // (#44) Error page for unknown routes
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Page not found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              state.uri.path,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/'),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    ),
    routes: [
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/', builder: (_, __) => const HomeShell()),
      GoRoute(path: '/auth', builder: (_, __) => const AuthScreen()),
      GoRoute(
        path: '/tasbih-list', 
        builder: (_, __) => const TasbihListScreen()
      ),
      GoRoute(
        path: '/tasbih', 
        builder: (context, state) {
          final id = state.uri.queryParameters['id'];
          final prefs = ProviderScope.containerOf(context).read(appPreferencesProvider);
          final String resolvedId = id ?? prefs.lastUsedTasbihId ?? 'default';
          // Save this as last used
          prefs.saveLastUsedTasbihId(resolvedId);
          return TasbihScreen(tasbihId: resolvedId);
        }
      ),
      GoRoute(path: '/asma', builder: (_, __) => const AsmaScreen()),
      GoRoute(path: '/quran', builder: (_, __) => const QuranScreen()),
      GoRoute(
        path: '/quran/:number',
        builder: (_, state) {
          final n = int.tryParse(state.pathParameters['number'] ?? '1') ?? 1;
          final ayahStr = state.uri.queryParameters['ayah'];
          final ayah = ayahStr != null ? int.tryParse(ayahStr) : null;
          return QuranReaderScreen(surahNumber: n, initialAyah: ayah);
        },
      ),
      GoRoute(
        path: '/quran/juz/:number',
        builder: (_, state) {
          final n = int.tryParse(state.pathParameters['number'] ?? '1') ?? 1;
          return JuzReaderScreen(juzNumber: n);
        },
      ),
      GoRoute(path: '/namaz', builder: (_, __) => const NamazGuideScreen()),
      GoRoute(path: '/hadith', builder: (_, __) => const HadithScreen()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/manual-times', builder: (_, __) => const ManualTimesScreen()),
      GoRoute(path: '/app-blocking', builder: (_, __) => const AppBlockingManager()),
      GoRoute(path: '/family', builder: (_, __) => const FamilyScreen()),
      GoRoute(path: '/family-dashboard', builder: (_, __) => const FamilyDashboardScreen()),
      GoRoute(path: '/family-login', builder: (_, __) => const FamilyLoginScreen()),
      GoRoute(path: '/qibla', builder: (_, __) => const CompassScreen()),
      GoRoute(path: '/paywall', builder: (_, __) => const PaywallScreen()),
      GoRoute(path: '/force-update', builder: (_, __) => const ForceUpdateScreen()),
      GoRoute(path: '/memorize', builder: (_, __) => const MemorizeListScreen()),
      GoRoute(
        path: '/memorize/:id',
        builder: (_, state) {
          final surahNum = int.tryParse(state.pathParameters['id'] ?? '1') ?? 1;
          return MemorizePlayerScreen(surahNumber: surahNum);
        },
      ),
    ],
  );
});
