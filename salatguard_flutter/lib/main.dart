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
import 'services/subscription_service.dart';
import 'data/repositories/auth_repository.dart';

/// (#100) Background message handler — now processes the message
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Process the message data
  final data = message.data;
  if (data.containsKey('type')) {
    switch (data['type']) {
      case 'prayer_reminder':
        // Trigger a local notification for prayer time
        final ns = NotificationService();
        await ns.initialize();
        await ns.showPrayerReminder(
          data['prayer'] ?? 'Prayer',
          data['time'] ?? '',
        );
        break;
      case 'subscription_update':
        // Handled on next app open via Firestore sync
        break;
    }
  }
}

@pragma("vm:entry-point")
void overlayMain() => overlay.overlayMain();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint('No .env file found, continuing without it');
  }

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
    _initServices();
  }

  Future<void> _initServices() async {
    // (#98) Initialize NotificationService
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

    // (#101) Subscribe to global announcements topic for all users (even anonymous/free)
    FirebaseMessaging.instance.subscribeToTopic('allUsers');

    // Initialize Google Play Billing for all users (including anonymous)
    // The auth stream will emit the current user (anonymous or signed-in)
    ref.read(authStateProvider).whenData((user) {
      if (user != null) {
        final subscriptionService = ref.read(subscriptionServiceProvider);
        subscriptionService.initialize(user.uid);
      }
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
