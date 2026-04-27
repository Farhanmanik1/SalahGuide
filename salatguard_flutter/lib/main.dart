import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/theme.dart';
import 'core/router.dart';
import 'data/local/preferences.dart';
import 'data/repositories/sync_repository.dart';
import 'features/notifications/notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'features/lock/overlay_main.dart' as overlay;

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Handle background messages
}

// ── Overlay entry point — flutter_overlay_window calls this ─────────────────
@pragma("vm:entry-point")
void overlayMain() => overlay.overlayMain();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables
  await dotenv.load(fileName: ".env");

  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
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

class SalatGuardApp extends ConsumerStatefulWidget {
  const SalatGuardApp({super.key});

  @override
  ConsumerState<SalatGuardApp> createState() => _SalatGuardAppState();
}

class _SalatGuardAppState extends ConsumerState<SalatGuardApp> {
  @override
  void initState() {
    super.initState();
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    final ns = NotificationService();
    await ns.initialize();
    
    // Attempt to sync the FCM token if logged in
    final token = await ns.getToken();
    if (token != null) {
      ref.read(syncRepositoryProvider).syncFcmToken(token);
    }
    
    // Listen for token refreshes
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      ref.read(syncRepositoryProvider).syncFcmToken(newToken);
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(routerProvider);
    
    return MaterialApp.router(
      title: 'SalahGuard',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
