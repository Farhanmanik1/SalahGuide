import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import '../../core/theme.dart';
import '../../data/repositories/prayer_repository.dart';
import '../../data/local/preferences.dart';
import '../../domain/models/prayer_time.dart';
import '../../features/lock/prayer_lock_service.dart';
import 'package:flutter/services.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  (double, double)? _coords;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _fetchLocation();
    _requestOverlayPermission();
    _checkUsagePermission();
  }

  static const _channel = MethodChannel('com.example.salatguard_flutter/app_lock');

  Future<void> _checkUsagePermission() async {
    final bool granted = await _channel.invokeMethod('checkUsagePermission');
    if (!granted && mounted) {
      _showUsagePrompt();
    }
  }

  void _showUsagePrompt() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('App Lock needs Usage Access to block Instagram.'),
        action: SnackBarAction(
          label: 'Grant',
          onPressed: () => _channel.invokeMethod('requestUsagePermission'),
        ),
        duration: const Duration(seconds: 10),
      ),
    );
  }

  Future<void> _fetchLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _locationError = 'Location services disabled');
        return;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.deniedForever) {
        setState(() => _locationError = 'Location permission denied');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.low);
      setState(() => _coords = (pos.latitude, pos.longitude));
    } catch (e) {
      setState(() => _locationError = '$e');
    }
  }

  Future<void> _requestOverlayPermission() async {
    // Ask for the "Display over other apps" permission if not yet granted
    final hasPermission = await FlutterOverlayWindow.isPermissionGranted();
    if (!hasPermission) {
      await FlutterOverlayWindow.requestPermission();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.primaryDark, AppTheme.primaryMid],
                  ),
                ),
                child: SafeArea(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                      const Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                          style: TextStyle(
                              color: AppTheme.accentGold, fontSize: 18)),
                      const SizedBox(height: 8),
                      const Text('SalatGuard',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold)),
                      Text(_dateString(),
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 13)),
                    ])),
              ),
            ),
            actions: [
              IconButton(
                  icon: const Icon(Icons.settings, color: Colors.white),
                  onPressed: () => context.push('/settings')),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                _PrayerCard(
                  coords: _coords,
                  locationError: _locationError,
                  onRetryLocation: _fetchLocation,
                ),
                const SizedBox(height: 16),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.4,
                  children: [
                    _FeatureTile('📿', 'Tasbih', 'Counter', '/tasbih',
                        const Color(0xFF0A3728)),
                    _FeatureTile('📚', 'Hadiths', 'Riyadh as-Salihin',
                        '/hadith', const Color(0xFF1B3A4B)),
                    _FeatureTile('✨', '99 Names', 'Asma-ul-Husna', '/asma',
                        const Color(0xFF2D1B69)),
                    _FeatureTile('📗', 'Al-Quran', 'Kanzul Iman', '/quran',
                        const Color(0xFF1B4332)),
                    _FeatureTile('🕌', 'Learn Namaz', 'Hanafi Guide', '/namaz',
                        const Color(0xFF064E3B)),
                    _FeatureTile('⚙️', 'Settings', 'App Settings', '/settings',
                        const Color(0xFF374151)),
                  ],
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  String _dateString() {
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }
}

class _FeatureTile extends StatelessWidget {
  final String emoji, title, subtitle, route;
  final Color color;
  const _FeatureTile(this.emoji, this.title, this.subtitle, this.route, this.color);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(route),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4))
          ],
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(height: 4),
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
              Text(subtitle,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.7), fontSize: 11)),
            ]),
      ),
    );
  }
}

class _PrayerCard extends ConsumerWidget {
  final (double, double)? coords;
  final String? locationError;
  final VoidCallback onRetryLocation;
  const _PrayerCard(
      {this.coords, this.locationError, required this.onRetryLocation});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (locationError != null) {
      return Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                const Icon(Icons.location_off, size: 40, color: Colors.orange),
                const SizedBox(height: 8),
                Text('Location error: $locationError',
                    textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: onRetryLocation,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Allow Location'),
                ),
              ])));
    }
    if (coords == null) {
      return const Card(
          child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator())));
    }

    final timesAsync = ref.watch(prayerTimesProvider(coords!));
    return timesAsync.when(
      loading: () => const Card(
          child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()))),
      error: (e, _) => Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Prayer times error: $e'))),
      data: (pt) {
        // When prayer times load, start the lock service
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final prefs = ref.read(appPreferencesProvider);
          final lockService = ref.read(prayerLockServiceProvider);
          lockService.start(
            prefs: prefs,
            fajr: pt.fajr,
            dhuhr: pt.dhuhr,
            asr: pt.asr,
            maghrib: pt.maghrib,
            isha: pt.isha,
          );
        });

        return Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4,
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Prayer Times',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppTheme.primaryDark)),
                    Text(pt.hijriDate.isNotEmpty ? pt.hijriDate : 'Today',
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey)),
                  ]),
                  const Icon(Icons.mosque, color: AppTheme.primaryDark),
                ]),
                const Divider(height: 20),
                ...[
                  ('Fajr 🌙', pt.fajr),
                  ('Dhuhr ☀️', pt.dhuhr),
                  ('Asr 🌤', pt.asr),
                  ('Maghrib 🌅', pt.maghrib),
                  ('Isha 🌙', pt.isha)
                ].map((p) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(p.$1,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w500)),
                            Text(p.$2,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryDark)),
                          ]),
                    )),
              ])),
        );
      },
    );
  }
}
