import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../data/repositories/prayer_repository.dart';
import '../../domain/models/prayer_time.dart';
import 'package:geolocator/geolocator.dart';

/// (#33) Connected to actual prayer times API instead of hardcoded values
class PrayersScreen extends ConsumerStatefulWidget {
  const PrayersScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<PrayersScreen> createState() => _PrayersScreenState();
}

class _PrayersScreenState extends ConsumerState<PrayersScreen> {
  PrayerTime? _prayerTime;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPrayerTimes();
  }

  Future<void> _loadPrayerTimes() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final repo = ref.read(prayerRepositoryProvider);
      final times = await repo.getTodayTimes(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      if (mounted) setState(() { _prayerTime = times; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppTheme.textDark : AppTheme.textLight;
    final subColor = isDark ? AppTheme.textSubDark : AppTheme.textSubLight;
    final cardBg = isDark ? AppTheme.cardDark : AppTheme.surfaceLight;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer Times'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPrayerTimes,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 48, color: AppTheme.error),
                      const SizedBox(height: 16),
                      Text('Failed to load prayer times', style: TextStyle(color: textColor)),
                      const SizedBox(height: 24),
                      ElevatedButton(onPressed: _loadPrayerTimes, child: const Text('Retry')),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Date header
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        children: [
                          Text(
                            DateFormat('EEEE, MMMM d, yyyy').format(DateTime.now()),
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textColor),
                          ),
                          if (_prayerTime?.hijriDate != null && _prayerTime!.hijriDate.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(_prayerTime!.hijriDate, style: TextStyle(fontSize: 13, color: AppTheme.accent)),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Prayer times list
                    ..._buildPrayerTiles(textColor, subColor, cardBg, borderColor),
                  ],
                ),
    );
  }

  List<Widget> _buildPrayerTiles(Color textColor, Color subColor, Color cardBg, Color borderColor) {
    if (_prayerTime == null) return [];

    final prayers = [
      {'name': 'Fajr', 'time': _prayerTime!.fajr, 'icon': Icons.brightness_5, 'color': Colors.orange},
      {'name': 'Sunrise', 'time': _prayerTime!.sunrise, 'icon': Icons.wb_sunny, 'color': Colors.amber},
      {'name': 'Dhuhr', 'time': _prayerTime!.dhuhr, 'icon': Icons.wb_sunny, 'color': Colors.yellow.shade700},
      {'name': 'Asr', 'time': _prayerTime!.asr, 'icon': Icons.light_mode, 'color': Colors.amber.shade700},
      {'name': 'Maghrib', 'time': _prayerTime!.maghrib, 'icon': Icons.brightness_3, 'color': Colors.deepOrange},
      {'name': 'Isha', 'time': _prayerTime!.isha, 'icon': Icons.nights_stay, 'color': Colors.indigo},
    ];

    final now = DateTime.now();
    String? nextPrayer;
    for (final p in prayers) {
      final parts = (p['time'] as String).split(':');
      if (parts.length == 2) {
        final h = int.tryParse(parts[0]) ?? 0;
        final m = int.tryParse(parts[1]) ?? 0;
        final prayerTime = DateTime(now.year, now.month, now.day, h, m);
        if (prayerTime.isAfter(now)) {
          nextPrayer = p['name'] as String;
          break;
        }
      }
    }

    return prayers.map((p) {
      final isNext = p['name'] == nextPrayer;
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isNext ? AppTheme.accent.withAlpha(15) : cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isNext ? AppTheme.accent : borderColor, width: isNext ? 2 : 1),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: (p['color'] as Color).withAlpha(25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(p['icon'] as IconData, color: p['color'] as Color, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p['name'] as String,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor),
                  ),
                  if (isNext)
                    Text('Next prayer', style: TextStyle(fontSize: 11, color: AppTheme.accent, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Text(
              p['time'] as String,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isNext ? AppTheme.accent : textColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}
