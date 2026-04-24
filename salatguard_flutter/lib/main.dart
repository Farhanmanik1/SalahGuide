import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme.dart';
import 'core/router.dart';
import 'data/local/preferences.dart';
import 'features/lock/overlay_main.dart' as overlay;

// ── Overlay entry point — flutter_overlay_window calls this ─────────────────
@pragma("vm:entry-point")
void overlayMain() => overlay.overlayMain();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const SalatGuardApp(),
    ),
  );
}

class SalatGuardApp extends StatelessWidget {
  const SalatGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SalatGuard',
      theme: AppTheme.lightTheme,
      routerConfig: goRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
