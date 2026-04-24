import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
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

class _HomeScreenState extends ConsumerState<HomeScreen> with WidgetsBindingObserver {
  (double, double)? _coords;
  String? _locationError;
  bool _permissionsChecked = false;

  static const _channel = MethodChannel('com.example.salatguard_flutter/app_lock');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fetchLocation();
    // Delay permission check until after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) => _runPermissionSetup());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Re-check permissions when user returns from Settings
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_permissionsChecked) {
      _runPermissionSetup();
    }
  }

  Future<void> _runPermissionSetup() async {
    if (!mounted) return;

    // Check Usage Access
    bool hasUsage = false;
    try { hasUsage = await _channel.invokeMethod('checkUsagePermission'); } catch (_) {}

    // Check Overlay Permission
    bool hasOverlay = false;
    try { hasOverlay = await _channel.invokeMethod('checkOverlayPermission'); } catch (_) {}

    if (!hasUsage || !hasOverlay) {
      if (!mounted) return;
      await _showPermissionDialog(hasUsage: hasUsage, hasOverlay: hasOverlay);
    } else {
      _permissionsChecked = true;
    }
  }

  Future<void> _showPermissionDialog({required bool hasUsage, required bool hasOverlay}) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _PermissionSetupDialog(
        hasUsage: hasUsage,
        hasOverlay: hasOverlay,
        channel: _channel,
      ),
    );
    // After dialog closes, re-check
    if (mounted) {
      bool u = false, o = false;
      try { u = await _channel.invokeMethod('checkUsagePermission'); } catch (_) {}
      try { o = await _channel.invokeMethod('checkOverlayPermission'); } catch (_) {}
      if (u && o) _permissionsChecked = true;
    }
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

// ══════════════════════════════════════════════════════════════════════════════
// PERMISSION SETUP DIALOG — shown on first launch if permissions are missing
// ══════════════════════════════════════════════════════════════════════════════

class _PermissionSetupDialog extends StatefulWidget {
  final bool hasUsage;
  final bool hasOverlay;
  final MethodChannel channel;
  const _PermissionSetupDialog({
    required this.hasUsage,
    required this.hasOverlay,
    required this.channel,
  });

  @override
  State<_PermissionSetupDialog> createState() => _PermissionSetupDialogState();
}

class _PermissionSetupDialogState extends State<_PermissionSetupDialog>
    with WidgetsBindingObserver {
  late bool _hasUsage;
  late bool _hasOverlay;

  @override
  void initState() {
    super.initState();
    _hasUsage = widget.hasUsage;
    _hasOverlay = widget.hasOverlay;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _recheckPermissions();
  }

  Future<void> _recheckPermissions() async {
    try {
      final u = await widget.channel.invokeMethod('checkUsagePermission') as bool;
      final o = await widget.channel.invokeMethod('checkOverlayPermission') as bool;
      if (mounted) {
        setState(() { _hasUsage = u; _hasOverlay = o; });
        if (u && o) Navigator.of(context).pop();
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final allGranted = _hasUsage && _hasOverlay;

    return AlertDialog(
      backgroundColor: const Color(0xFF0D2314),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Column(
        children: [
          Text('🕌', style: TextStyle(fontSize: 40)),
          SizedBox(height: 8),
          Text('SalatGuard Setup',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'SalatGuard needs these permissions to block distracting apps during prayer times:',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 20),

          // Permission 1: Usage Access
          _PermissionRow(
            icon: Icons.bar_chart,
            label: 'Usage Access',
            description: 'Detect which app is open',
            granted: _hasUsage,
            onGrant: () => widget.channel.invokeMethod('requestUsagePermission'),
          ),
          const SizedBox(height: 12),

          // Permission 2: Overlay
          _PermissionRow(
            icon: Icons.layers,
            label: 'Display Over Apps',
            description: 'Show the prayer lock screen',
            granted: _hasOverlay,
            onGrant: () => widget.channel.invokeMethod('requestOverlayPermission'),
          ),

          if (allGranted) ...[
            const SizedBox(height: 20),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 20),
                SizedBox(width: 8),
                Text('All permissions granted!',
                    style: TextStyle(color: Color(0xFF4CAF50), fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ],
      ),
      actions: allGranted
          ? [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Continue ▸',
                    style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
              ),
            ]
          : [
              TextButton(
                onPressed: _recheckPermissions,
                child: const Text('I granted them ↺',
                    style: TextStyle(color: Colors.white70)),
              ),
            ],
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final bool granted;
  final VoidCallback onGrant;

  const _PermissionRow({
    required this.icon,
    required this.label,
    required this.description,
    required this.granted,
    required this.onGrant,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: granted ? const Color(0xFF1B4332) : const Color(0xFF2A1A0A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: granted ? const Color(0xFF4CAF50) : const Color(0xFFD4AF37), size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                Text(description, style: const TextStyle(
                    color: Colors.white60, fontSize: 11)),
              ],
            ),
          ),
          if (granted)
            const Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 24)
          else
            ElevatedButton(
              onPressed: onGrant,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD4AF37),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Grant', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
        ],
      ),
    );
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
