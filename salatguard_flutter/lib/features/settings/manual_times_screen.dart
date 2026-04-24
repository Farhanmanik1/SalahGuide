import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../data/local/preferences.dart';
import '../../data/repositories/prayer_repository.dart';

class ManualTimesScreen extends ConsumerStatefulWidget {
  const ManualTimesScreen({super.key});

  @override
  ConsumerState<ManualTimesScreen> createState() => _ManualTimesScreenState();
}

class _ManualTimesScreenState extends ConsumerState<ManualTimesScreen> {
  // Current time-of-day values for each prayer
  late Map<String, TimeOfDay> _times;
  bool _saved = false;

  // Prayer display names and keys
  static const _prayers = [
    ('Fajr', 'fajr', '🌙'),
    ('Sunrise', 'sunrise', '🌅'),
    ('Dhuhr', 'dhuhr', '☀️'),
    ('Asr', 'asr', '🌤️'),
    ('Maghrib', 'maghrib', '🌆'),
    ('Isha', 'isha', '🌙'),
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedTimes();
  }

  void _loadSavedTimes() {
    final prefs = ref.read(appPreferencesProvider);
    final saved = prefs.manualTimes;

    // Defaults if nothing saved yet
    final defaults = {
      'fajr': '05:00',
      'sunrise': '06:30',
      'dhuhr': '12:30',
      'asr': '15:45',
      'maghrib': '18:30',
      'isha': '20:00',
    };

    _times = {};
    for (final (_, key, _) in _prayers) {
      final raw = saved?[key] ?? defaults[key]!;
      final parts = raw.split(':');
      _times[key] = TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 0,
        minute: int.tryParse(parts[1]) ?? 0,
      );
    }
  }

  Future<void> _pickTime(BuildContext context, String key) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _times[key]!,
      helpText: 'Set ${key[0].toUpperCase()}${key.substring(1)} time',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppTheme.primaryDark,
            onPrimary: Colors.white,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _times[key] = picked;
        _saved = false;
      });
    }
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatDisplay(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Future<void> _save() async {
    final prefs = ref.read(appPreferencesProvider);
    final timesMap = {
      for (final entry in _times.entries) entry.key: _formatTime(entry.value),
    };
    await prefs.saveManualTimes(timesMap);
    // Increment version so home screen prayer card rebuilds immediately
    ref.read(manualTimesVersionProvider.notifier).increment();
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(children: [
          Icon(Icons.check_circle, color: Colors.white),
          SizedBox(width: 8),
          Text('Prayer times saved — updating now!'),
        ]),
        backgroundColor: AppTheme.primaryDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Manual Prayer Times', style: TextStyle(fontWeight: FontWeight.bold)),
          Text('Tap a prayer to change its time', style: TextStyle(fontSize: 11, color: Colors.grey)),
        ]),
        actions: [
          if (_saved)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.check_circle, color: Colors.green),
            ),
        ],
      ),
      body: Column(
        children: [
          // Info banner
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.primaryDark.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.primaryDark.withOpacity(0.2)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: AppTheme.primaryDark, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'These times override the GPS-based calculation. Make sure "Use Manual Times" is enabled in Settings.',
                    style: TextStyle(fontSize: 13, color: AppTheme.primaryDark),
                  ),
                ),
              ],
            ),
          ),

          // Prayer time rows
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _prayers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final (name, key, emoji) = _prayers[i];
                final time = _times[key]!;
                return _PrayerTimeTile(
                  emoji: emoji,
                  name: name,
                  time: _formatDisplay(time),
                  onTap: () => _pickTime(context, key),
                );
              },
            ),
          ),

          // Save button
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_alt, color: Colors.white),
                label: const Text('Save Times', style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryDark,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 4,
                  shadowColor: AppTheme.primaryDark.withOpacity(0.4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerTimeTile extends StatelessWidget {
  final String emoji;
  final String name;
  final String time;
  final VoidCallback onTap;

  const _PrayerTimeTile({
    required this.emoji,
    required this.name,
    required this.time,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Row(
          children: [
            // Icon bubble
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.primaryDark.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 22))),
            ),
            const SizedBox(width: 14),
            // Name
            Expanded(
              child: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
            ),
            // Time chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.primaryDark,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                time,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.edit, size: 18, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
