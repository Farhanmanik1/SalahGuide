import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/home/home_screen.dart';
import '../features/tasbih/tasbih_screen.dart';
import '../features/asma/asma_screen.dart';
import '../features/quran/quran_screen.dart';
import '../features/namaz/namaz_guide_screen.dart';
import '../features/hadith/hadith_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/manual_times_screen.dart';
import '../features/auth/auth_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../data/repositories/auth_repository.dart';
import '../data/local/preferences.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final prefs = ref.watch(appPreferencesProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isDone = prefs.onboardingDone;
      if (!isDone && state.uri.path != '/onboarding') {
        return '/onboarding';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
      GoRoute(path: '/auth', builder: (_, __) => const AuthScreen()),
      GoRoute(path: '/tasbih', builder: (_, __) => const TasbihScreen()),
      GoRoute(path: '/asma', builder: (_, __) => const AsmaScreen()),
      GoRoute(path: '/quran', builder: (_, __) => const QuranScreen()),
      GoRoute(
        path: '/quran/:number',
        builder: (_, state) {
          final n = int.tryParse(state.pathParameters['number'] ?? '1') ?? 1;
          return QuranReaderScreen(surahNumber: n);
        },
      ),
      GoRoute(path: '/namaz', builder: (_, __) => const NamazGuideScreen()),
      GoRoute(path: '/hadith', builder: (_, __) => const HadithScreen()),
      GoRoute(
        path: '/hadith/:id',
        builder: (_, state) {
          final id = state.pathParameters['id'] ?? '1';
          return HadithDetailScreen(id: id);
        },
      ),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/settings/manual-times', builder: (_, __) => const ManualTimesScreen()),
    ],
  );
});
