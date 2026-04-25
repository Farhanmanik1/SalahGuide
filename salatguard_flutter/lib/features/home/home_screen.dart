import 'dart:async';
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
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  static const _channel = MethodChannel('com.example.salatguard_flutter/app_lock');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fetchLocation();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runPermissionSetup());
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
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
    bool hasUsage = false;
    bool hasOverlay = false;
    try { hasUsage = await _channel.invokeMethod('checkUsagePermission'); } catch (_) {}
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
      builder: (ctx) => _PermissionSetupDialog(hasUsage: hasUsage, hasOverlay: hasOverlay, channel: _channel),
    );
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
      if (!serviceEnabled) { setState(() => _locationError = 'Location services disabled'); return; }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.deniedForever) { setState(() => _locationError = 'Location permission denied'); return; }
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.low);
      setState(() => _coords = (pos.latitude, pos.longitude));
    } catch (e) { setState(() => _locationError = '$e'); }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppTheme.bgDark : AppTheme.bgLight;

    return Scaffold(
      backgroundColor: bg,
      body: CustomScrollView(
        slivers: [
          _buildHeader(isDark),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  _PrayerHeroCard(coords: _coords, locationError: _locationError, now: _now, onRetry: _fetchLocation),
                  const SizedBox(height: 20),
                  _sectionLabel('Islamic Tools', isDark),
                  const SizedBox(height: 12),
                  _featureGrid(context),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return SliverAppBar(
      expandedHeight: 160,
      pinned: true,
      stretch: true,
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground],
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [const Color(0xFF0F2E1A), const Color(0xFF0A1F12)]
                  : [const Color(0xFF14532D), const Color(0xFF166534)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          'السَّلَامُ عَلَيْكُمْ',
                          style: TextStyle(color: AppTheme.gold, fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        const Text('SalatGuard', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                        Text(_dateString(), style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 12)),
                      ]),
                      Row(children: [
                        _HeaderBtn(icon: Icons.settings_outlined, onTap: () => context.push('/settings')),
                      ]),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text, bool isDark) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.5,
      color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
    ),
  );

  Widget _featureGrid(BuildContext context) {
    final tiles = [
      _TileData('📿', 'Tasbih', 'Dhikr Counter', '/tasbih', const Color(0xFF064E3B), const Color(0xFF047857)),
      _TileData('📚', 'Hadiths', 'Riyadh as-Salihin', '/hadith', const Color(0xFF1E3A5F), const Color(0xFF1D4ED8)),
      _TileData('✨', '99 Names', 'Asma-ul-Husna', '/asma', const Color(0xFF3B1F5E), const Color(0xFF7C3AED)),
      _TileData('📗', 'Al-Quran', 'Kanzul Iman', '/quran', const Color(0xFF14532D), const Color(0xFF166534)),
      _TileData('🕌', 'Namaz Guide', 'Hanafi Steps', '/namaz', const Color(0xFF431407), const Color(0xFFB45309)),
      _TileData('⚙️', 'Settings', 'Preferences', '/settings', const Color(0xFF1F2937), const Color(0xFF374151)),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tiles.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.35,
      ),
      itemBuilder: (ctx, i) => _FeatureTile(data: tiles[i]),
    );
  }

  String _dateString() {
    final now = DateTime.now();
    const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    const d = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    return '${d[now.weekday-1]}, ${now.day} ${m[now.month-1]} ${now.year}';
  }
}

class _HeaderBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _HeaderBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    ),
  );
}

class _TileData {
  final String emoji, title, subtitle, route;
  final Color from, to;
  const _TileData(this.emoji, this.title, this.subtitle, this.route, this.from, this.to);
}

class _FeatureTile extends StatelessWidget {
  final _TileData data;
  const _FeatureTile({required this.data});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => context.push(data.route),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [data.from, data.to]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: data.to.withOpacity(0.25), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(data.emoji, style: const TextStyle(fontSize: 30)),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(data.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: -0.2)),
            Text(data.subtitle, style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 11)),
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

    if (locationError != null) {
      return _ErrorCard(message: locationError!, onRetry: onRetry, isDark: isDark);
    }
    if (coords == null) {
      return _LoadingCard(isDark: isDark, message: 'Getting location…');
    }

    final timesAsync = ref.watch(prayerTimesProvider(coords!));
    return timesAsync.when(
      loading: () => _LoadingCard(isDark: isDark, message: 'Loading prayer times…'),
      error: (e, _) => _ErrorCard(message: 'Failed to load prayer times', onRetry: onRetry, isDark: isDark),
      data: (pt) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final prefs = ref.read(appPreferencesProvider);
          final lockService = ref.read(prayerLockServiceProvider);
          lockService.start(prefs: prefs, fajr: pt.fajr, dhuhr: pt.dhuhr, asr: pt.asr, maghrib: pt.maghrib, isha: pt.isha);
        });
        return _PrayerCard(pt: pt, now: now, isDark: isDark);
      },
    );
  }
}

class _LoadingCard extends StatelessWidget {
  final bool isDark;
  final String message;
  const _LoadingCard({required this.isDark, required this.message});

  @override
  Widget build(BuildContext context) => Container(
    height: 200,
    decoration: BoxDecoration(
      color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
    ),
    child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const CircularProgressIndicator(color: AppTheme.gold),
      const SizedBox(height: 12),
      Text(message, style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight, fontSize: 13)),
    ])),
  );
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final bool isDark;
  const _ErrorCard({required this.message, required this.onRetry, required this.isDark});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
    ),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.location_off_outlined, size: 40, color: AppTheme.gold),
      const SizedBox(height: 10),
      Text(message, textAlign: TextAlign.center, style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
      const SizedBox(height: 14),
      ElevatedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh, size: 16), label: const Text('Retry')),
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
      ('Fajr', pt.fajr, '🌙'),
      ('Dhuhr', pt.dhuhr, '☀️'),
      ('Asr', pt.asr, '🌤'),
      ('Maghrib', pt.maghrib, '🌅'),
      ('Isha', pt.isha, '🌙'),
    ];

    // Find next prayer
    String nextName = 'Fajr';
    String nextTime = pt.fajr;
    String nextEmoji = '🌙';
    Duration? countdown;

    for (final (name, time, emoji) in prayers) {
      final parts = time.split(':');
      if (parts.length == 2) {
        final h = int.tryParse(parts[0]) ?? 0;
        final m = int.tryParse(parts[1]) ?? 0;
        final prayerDt = DateTime(now.year, now.month, now.day, h, m);
        if (prayerDt.isAfter(now)) {
          nextName = name;
          nextTime = time;
          nextEmoji = emoji;
          countdown = prayerDt.difference(now);
          break;
        }
      }
    }

    final String countdownStr = countdown != null
        ? '${countdown.inHours}h ${countdown.inMinutes.remainder(60)}m ${countdown.inSeconds.remainder(60)}s'
        : 'Now';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF0F2A1A), const Color(0xFF0A1D12)]
              : [const Color(0xFF14532D), const Color(0xFF166534)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppTheme.primaryDark.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Next prayer hero
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Next Prayer', style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.2), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.gold.withOpacity(0.4))),
                  child: Text(pt.hijriDate.isNotEmpty ? pt.hijriDate : 'Today', style: const TextStyle(color: AppTheme.gold, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Text(nextEmoji, style: const TextStyle(fontSize: 36)),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(nextName, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                  Text(nextTime, style: TextStyle(color: AppTheme.gold, fontSize: 16, fontWeight: FontWeight.w600)),
                ]),
                const Spacer(),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('Begins in', style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(countdownStr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14, fontFeatures: [FontFeature.tabularFigures()])),
                ]),
              ]),
            ]),
          ),

          // Divider
          Divider(color: Colors.white.withOpacity(0.1), height: 1),

          // All prayer times
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: prayers.map((p) {
                final isNext = p.$1 == nextName;
                return Column(
                  children: [
                    Text(p.$3, style: const TextStyle(fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(p.$1, style: TextStyle(
                      color: isNext ? AppTheme.gold : Colors.white.withOpacity(0.55),
                      fontSize: 11,
                      fontWeight: isNext ? FontWeight.w700 : FontWeight.w400,
                    )),
                    const SizedBox(height: 2),
                    Text(p.$2, style: TextStyle(
                      color: isNext ? Colors.white : Colors.white.withOpacity(0.7),
                      fontSize: 13,
                      fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
                    )),
                    if (isNext) ...[
                      const SizedBox(height: 4),
                      Container(width: 20, height: 2, decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(2))),
                    ],
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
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
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final allGranted = _hasUsage && _hasOverlay;
    return AlertDialog(
      backgroundColor: AppTheme.cardDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: AppTheme.borderDark)),
      title: const Column(children: [
        Text('🕌', style: TextStyle(fontSize: 44)),
        SizedBox(height: 8),
        Text('Setup Required', style: TextStyle(color: AppTheme.textDark, fontWeight: FontWeight.w800, fontSize: 20)),
      ]),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Grant these permissions to enable the Prayer Lock.', textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSubDark, fontSize: 13)),
        const SizedBox(height: 20),
        _PermRow(icon: Icons.bar_chart_rounded, label: 'Usage Access', desc: 'Detect which app is open', granted: _hasUsage, onGrant: () => widget.channel.invokeMethod('requestUsagePermission')),
        const SizedBox(height: 10),
        _PermRow(icon: Icons.layers_rounded, label: 'Display Over Apps', desc: 'Show the lock screen', granted: _hasOverlay, onGrant: () => widget.channel.invokeMethod('requestOverlayPermission')),
        if (allGranted) ...[const SizedBox(height: 16), const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 20), SizedBox(width: 8), Text('All set!', style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.w700))])],
      ]),
      actions: [
        if (allGranted)
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Let\'s Go →', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w700)))
        else
          TextButton(onPressed: _recheck, child: const Text('I granted them ↺', style: TextStyle(color: AppTheme.textSubDark))),
      ],
    );
  }
}

class _PermRow extends StatelessWidget {
  final IconData icon; final String label, desc; final bool granted; final VoidCallback onGrant;
  const _PermRow({required this.icon, required this.label, required this.desc, required this.granted, required this.onGrant});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: granted ? const Color(0xFF14532D).withOpacity(0.3) : AppTheme.cardHighDark,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: granted ? AppTheme.primaryLight.withOpacity(0.3) : AppTheme.borderDark),
    ),
    child: Row(children: [
      Icon(icon, color: granted ? AppTheme.success : AppTheme.gold, size: 22),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: AppTheme.textDark, fontWeight: FontWeight.w700, fontSize: 13)),
        Text(desc, style: const TextStyle(color: AppTheme.textSubDark, fontSize: 11)),
      ])),
      if (granted)
        const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 22)
      else
        TextButton(onPressed: onGrant, style: TextButton.styleFrom(
          backgroundColor: AppTheme.gold, foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ), child: const Text('Grant', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
    ]),
  );
}
