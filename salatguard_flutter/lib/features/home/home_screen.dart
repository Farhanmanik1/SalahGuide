import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../data/repositories/prayer_repository.dart';
import '../../data/local/preferences.dart';
import '../../domain/models/prayer_time.dart';
import '../../features/lock/prayer_lock_service.dart';
import '../../data/repositories/sync_repository.dart';
import '../../data/repositories/app_blocking_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/user_repository.dart';


class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with WidgetsBindingObserver {
  (double, double)? _coords;
  String? _locationError;
  bool _permissionsChecked = false;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  static const _channel = MethodChannel('com.example.salatguard_flutter/app_lock');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fetchLocation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runPermissionSetup();
      _syncStreak();
      _startLockService(); // Seed native service initially
    });
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }



  void _startLockService() async {
    if (!mounted || _coords == null) return;
    try {
      final uid = await ref.read(userIdProvider.future);
      if (!mounted || uid.isEmpty) return;

      final pt = await ref.read(prayerTimesProvider(_coords!).future);
      if (!mounted) return;
      final apps = await ref.read(blockedAppsProvider(uid).future);
      if (!mounted) return;
      final prefs = ref.read(appPreferencesProvider);
      await ref.read(prayerLockServiceProvider).start(
        prefs: prefs,
        fajr: pt.fajr,
        dhuhr: pt.dhuhr,
        asr: pt.asr,
        maghrib: pt.maghrib,
        isha: pt.isha,
        blockedApps: apps.map((a) => a.packageName).toList(),
        fullPhoneLock: false, // Feature removed
      );
    } catch (e) {
      debugPrint('Error starting prayer lock service: $e');
    }
  }

  Future<void> _syncStreak() async {
    try {
      final syncRepo = ref.read(syncRepositoryProvider);
      final prefs = ref.read(appPreferencesProvider);
      final data = await syncRepo.fetchQuranStreak();
      if (data != null && data['quranStreak'] != null) {
        final remoteStreak = data['quranStreak'] as int;
        final remoteDate = data['lastQuranReadDate'] as String? ?? '';
        
        // If remote has a streak and local doesn't, or remote is higher (simplistic sync)
        if (remoteStreak > prefs.quranStreak || prefs.lastQuranReadDate.isEmpty) {
          await prefs.syncQuranStreak(remoteStreak, remoteDate);
          if (mounted) setState(() {});
        }
      }
    } catch (e) {
      debugPrint('Error syncing streak: $e');
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_permissionsChecked) {
      _runPermissionSetup();
    }
  }

  Future<void> _runPermissionSetup() async {
    if (!mounted) return;
    bool hasUsage = false, hasOverlay = false;
    try { hasUsage  = await _channel.invokeMethod('checkUsagePermission'); } catch (e) { debugPrint('Usage check err: $e'); }
    try { hasOverlay = await _channel.invokeMethod('checkOverlayPermission'); } catch (e) { debugPrint('Overlay check err: $e'); }
    if (!hasUsage || !hasOverlay) {
      if (!mounted) return;
      await _showPermissionDialog(hasUsage: hasUsage, hasOverlay: hasOverlay);
    } else { _permissionsChecked = true; }
  }

  Future<void> _showPermissionDialog({required bool hasUsage, required bool hasOverlay}) async {
    await showDialog(context: context, barrierDismissible: false,
      builder: (ctx) => _PermissionSetupDialog(hasUsage: hasUsage, hasOverlay: hasOverlay, channel: _channel));
    if (mounted) {
      bool u = false, o = false;
      try { u = await _channel.invokeMethod('checkUsagePermission'); } catch (e) { debugPrint('Usage check err: $e'); }
      try { o = await _channel.invokeMethod('checkOverlayPermission'); } catch (e) { debugPrint('Overlay check err: $e'); }
      if (u && o) _permissionsChecked = true;
    }
  }

  Future<void> _fetchLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      if (!serviceEnabled) { setState(() => _locationError = 'Location services disabled'); return; }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (!mounted) return;
      if (perm == LocationPermission.deniedForever) { setState(() => _locationError = 'Location permission denied'); return; }
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.low);
      if (!mounted) return;
      setState(() => _coords = (pos.latitude, pos.longitude));
      // Seed the native service now that we have coordinates
      _startLockService();
    } catch (e) { 
      if (!mounted) return;
      setState(() => _locationError = '$e'); 
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final userIdAsync = ref.watch(userIdProvider);
    final uid = userIdAsync.value;
    if (uid != null && uid.isNotEmpty) {
      // Listen to changes safely by creating a combined provider or ensuring we don't conditionally listen in a way that breaks Riverpod
      // Actually, we can just watch the values and call _startLockService when they change using a Provider that handles the side effect, 
      // but to avoid the `ref.listen` bug during back navigations, we'll listen carefully without fullPhoneLockStatusProvider.
      ref.listen(blockedAppsProvider(uid), (prev, next) {
        if (prev != next) _startLockService();
      });
      if (_coords != null) {
        ref.listen(prayerTimesProvider(_coords!), (prev, next) {
           if (prev != next) _startLockService();
        });
      }
    }

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
          // ── Flat AppBar ─────────────────────────────────────────────────
          SliverAppBar(
            pinned: true,
            backgroundColor: isDark ? AppTheme.bgDark : AppTheme.bgLight,
            title: Text('Faaris',
              style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 20,
                color: isDark ? AppTheme.textDark : AppTheme.textLight)),
            actions: [
              // ── Streak Badge ──
              Consumer(
                builder: (context, ref, _) {
                  final streak = ref.watch(appPreferencesProvider).quranStreak;
                  if (streak == 0) return const SizedBox.shrink();
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.accent.withAlpha(38),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.accent.withAlpha(76)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🔥', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 4),
                        Text('$streak', style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.accent, fontSize: 13)),
                      ],
                    ),
                  );
                },
              ),
              IconButton(
                icon: Icon(Icons.settings_outlined,
                  color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                onPressed: () => context.push('/settings'),
              ),
            ],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Date strip ──────────────────────────────────────────
                  Text(_dateString(),
                    style: TextStyle(fontSize: 13, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight, height: 1.5)),
                  const SizedBox(height: 20),

                  // ── Prayer Times Card ───────────────────────────────────
                  _PrayerHeroCard(coords: _coords, locationError: _locationError, now: _now, onRetry: _fetchLocation),
                  const SizedBox(height: 32),

                  // ── Section label ────────────────────────────────────────
                  Text('TOOLS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.5,
                    color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
                  const SizedBox(height: 12),

                  // ── Feature grid ─────────────────────────────────────────
                  _featureGrid(context, isDark),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  ],
),
);
  }

  Widget _featureGrid(BuildContext context, bool isDark) {
    final tiles = [
      _TileData(Icons.menu_book_rounded,  'Al-Quran',     'Kanzul Iman',        '/quran'),
      _TileData(Icons.headset_mic_rounded,'Memorize',     'Line by line audio', '/memorize'),
      _TileData(Icons.auto_stories,       'Bahar-e-Shariat', 'Islamic law & rulings', '/hadith'),
      _TileData(Icons.mosque_rounded,     'Namaz Guide',  'Hanafi steps',       '/namaz'),
      _TileData(Icons.blur_circular,      'Tasbih',       'Dhikr counter',      '/tasbih'),
      _TileData(Icons.star_outline,       '99 Names',     'Asma-ul-Husna',      '/asma'),
      _TileData(Icons.explore_outlined,   'Qibla',        'Compass',            '/qibla'),
      _TileData(Icons.settings_outlined,  'Settings',     'Preferences',        '/settings'),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tiles.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.55,
      ),
      itemBuilder: (ctx, i) => _FeatureTile(data: tiles[i], isDark: isDark),
    );
  }

  String _dateString() {
    final now = DateTime.now();
    const months = ['January','February','March','April','May','June','July','August','September','October','November','December'];
    const days   = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }
}

// ── Feature Tile ──────────────────────────────────────────────────────────────

class _TileData {
  final IconData icon;
  final String title, subtitle, route;
  const _TileData(this.icon, this.title, this.subtitle, this.route);
}

class _FeatureTile extends StatelessWidget {
  final _TileData data;
  final bool isDark;
  const _FeatureTile({required this.data, required this.isDark});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => context.push(data.route),
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(data.icon, color: AppTheme.accent, size: 22),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(data.title,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, height: 1.3,
                color: isDark ? AppTheme.textDark : AppTheme.textLight)),
            const SizedBox(height: 2),
            Text(data.subtitle,
              style: TextStyle(fontSize: 11, height: 1.5,
                color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
          ]),
        ],
      ),
    ),
  );
}

// ── Prayer Hero Card ──────────────────────────────────────────────────────────

class _PrayerHeroCard extends ConsumerWidget {
  final (double, double)? coords;
  final String? locationError;
  final DateTime now;
  final VoidCallback onRetry;
  const _PrayerHeroCard({this.coords, this.locationError, required this.now, required this.onRetry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (locationError != null) return _ErrorCard(message: locationError!, onRetry: onRetry, isDark: isDark);
    if (coords == null) return _LoadingCard(isDark: isDark);

    final timesAsync = ref.watch(prayerTimesProvider(coords!));
    final authState = ref.watch(authStateProvider);

    return timesAsync.when(
      loading: () => _LoadingCard(isDark: isDark),
      error: (_, __) => _ErrorCard(message: 'Failed to load prayer times', onRetry: onRetry, isDark: isDark),
      data: (pt) => _PrayerCard(pt: pt, now: now, isDark: isDark),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  final bool isDark;
  const _LoadingCard({required this.isDark});
  @override
  Widget build(BuildContext context) => Container(
    height: 80,
    decoration: BoxDecoration(
      color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
    ),
    child: const Center(child: CircularProgressIndicator(color: AppTheme.accent, strokeWidth: 2)),
  );
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final bool isDark;
  const _ErrorCard({required this.message, required this.onRetry, required this.isDark});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
    ),
    child: Row(children: [
      const Icon(Icons.location_off_outlined, size: 20, color: AppTheme.accent),
      const SizedBox(width: 12),
      Expanded(child: Text(message, style: TextStyle(fontSize: 13, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight))),
      TextButton(onPressed: onRetry, child: const Text('Retry')),
    ]),
  );
}

class _PrayerCard extends StatelessWidget {
  final PrayerTime pt;
  final DateTime now;
  final bool isDark;
  const _PrayerCard({required this.pt, required this.now, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final prayers = [
      ('Fajr',    pt.fajr),
      ('Dhuhr',   pt.dhuhr),
      ('Asr',     pt.asr),
      ('Maghrib', pt.maghrib),
      ('Isha',    pt.isha),
    ];

    String nextName = prayers.last.$1;
    String nextTime = prayers.last.$2;
    Duration? countdown;

    for (final (name, time) in prayers) {
      final parts = time.split(':');
      if (parts.length == 2) {
        final prayerDt = DateTime(now.year, now.month, now.day,
          int.tryParse(parts[0]) ?? 0, int.tryParse(parts[1]) ?? 0);
        if (prayerDt.isAfter(now)) { nextName = name; nextTime = time; countdown = prayerDt.difference(now); break; }
      }
    }

    final countdownStr = countdown != null
        ? '${countdown.inHours}h ${countdown.inMinutes.remainder(60)}m ${countdown.inSeconds.remainder(60)}s'
        : 'Now';

    final bg = isDark ? AppTheme.cardDark : AppTheme.surfaceLight;
    final border = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final subText = isDark ? AppTheme.textSubDark : AppTheme.textSubLight;
    final mainText = isDark ? AppTheme.textDark : AppTheme.textLight;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Next prayer row ──
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('NEXT PRAYER', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: subText)),
              const SizedBox(height: 4),
              Text(nextName, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: mainText, height: 1.2)),
              Text(nextTime, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.accent)),
            ]),
            const Spacer(),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('BEGINS IN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: subText)),
              const SizedBox(height: 4),
              Text(countdownStr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: mainText,
                fontFeatures: const [FontFeature.tabularFigures()])),
              if (pt.hijriDate.isNotEmpty)
                Text(pt.hijriDate, style: TextStyle(fontSize: 11, color: AppTheme.accent)),
            ]),
          ]),
        ),

        Divider(height: 1, color: border),

        // ── All prayers row ──
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: prayers.map((p) {
              final isNext = p.$1 == nextName;
              return Column(children: [
                Text(p.$1, style: TextStyle(
                  fontSize: 11, height: 1.5,
                  color: isNext ? AppTheme.accent : subText,
                  fontWeight: isNext ? FontWeight.w700 : FontWeight.w400,
                )),
                const SizedBox(height: 2),
                Text(p.$2, style: TextStyle(
                  fontSize: 13, height: 1.4,
                  color: isNext ? mainText : subText,
                  fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
                )),
                if (isNext) ...[
                  const SizedBox(height: 4),
                  Container(width: 16, height: 2, color: AppTheme.accent),
                ],
              ]);
            }).toList(),
          ),
        ),
      ]),
    );
  }
}

// ── Permission Dialog ─────────────────────────────────────────────────────────

class _PermissionSetupDialog extends StatefulWidget {
  final bool hasUsage, hasOverlay;
  final MethodChannel channel;
  const _PermissionSetupDialog({required this.hasUsage, required this.hasOverlay, required this.channel});
  @override
  State<_PermissionSetupDialog> createState() => _PermissionSetupDialogState();
}

class _PermissionSetupDialogState extends State<_PermissionSetupDialog> with WidgetsBindingObserver {
  late bool _hasUsage, _hasOverlay;
  @override
  void initState() { super.initState(); _hasUsage = widget.hasUsage; _hasOverlay = widget.hasOverlay; WidgetsBinding.instance.addObserver(this); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.resumed) _recheck(); }

  Future<void> _recheck() async {
    try {
      final u = await widget.channel.invokeMethod('checkUsagePermission') as bool;
      final o = await widget.channel.invokeMethod('checkOverlayPermission') as bool;
      if (mounted) {
        setState(() { _hasUsage = u; _hasOverlay = o; });
        if (u && o) Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint('Permission recheck error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final allGranted = _hasUsage && _hasOverlay;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AlertDialog(
      backgroundColor: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? AppTheme.borderDark : AppTheme.borderLight)),
      title: const Column(children: [
        Icon(Icons.mosque_rounded, size: 40, color: AppTheme.accent),
        SizedBox(height: 8),
        Text('Setup Required', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      ]),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Grant these permissions to enable the Prayer Lock.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight, height: 1.5)),
        const SizedBox(height: 20),
        _PermRow(icon: Icons.bar_chart_rounded, label: 'Usage Access', desc: 'Detect which app is open', granted: _hasUsage, onGrant: () => widget.channel.invokeMethod('requestUsagePermission')),
        const SizedBox(height: 10),
        _PermRow(icon: Icons.layers_rounded, label: 'Display Over Apps', desc: 'Show the lock screen', granted: _hasOverlay, onGrant: () => widget.channel.invokeMethod('requestOverlayPermission')),
        if (allGranted) ...[
          const SizedBox(height: 16),
          const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 18),
            SizedBox(width: 8),
            Text('All set!', style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.w700)),
          ]),
        ],
      ]),
      actions: [
        if (allGranted)
          TextButton(onPressed: () => Navigator.of(context).pop(),
            child: const Text("Let's Go", style: TextStyle(color: AppTheme.accent, fontWeight: FontWeight.w700)))
        else
          TextButton(onPressed: _recheck, child: Text('I granted them', style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight))),
      ],
    );
  }
}

class _PermRow extends StatelessWidget {
  final IconData icon; final String label, desc; final bool granted; final VoidCallback onGrant;
  const _PermRow({required this.icon, required this.label, required this.desc, required this.granted, required this.onGrant});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.bgLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: granted ? AppTheme.accent.withAlpha(127) : (isDark ? AppTheme.borderDark : AppTheme.borderLight)),
      ),
      child: Row(children: [
        Icon(icon, color: granted ? AppTheme.success : AppTheme.accent, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          Text(desc, style: TextStyle(fontSize: 11, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight, height: 1.5)),
        ])),
        if (granted)
          const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 20)
        else
          TextButton(
            onPressed: onGrant,
            style: TextButton.styleFrom(
              backgroundColor: AppTheme.accent, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
            child: const Text('Grant'),
          ),
      ]),
    );
  }
}
