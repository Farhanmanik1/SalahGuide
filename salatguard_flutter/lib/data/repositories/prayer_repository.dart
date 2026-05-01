import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/prayer_time.dart';
import '../remote/prayer_api.dart';
import '../local/database.dart';
import '../local/preferences.dart';

class PrayerRepository {
  final PrayerApiService _api;
  final AppDatabase _db;
  final AppPreferences _prefs;

  PrayerRepository(this._api, this._db, this._prefs);

  Future<PrayerTime> getTodayTimes({
    required double latitude,
    required double longitude,
  }) async {
    // Return manual times if user prefers them
    if (_prefs.useManualTimes) {
      final manual = _prefs.manualTimes;
      if (manual != null) {
        // (#38) Compute a basic Hijri date placeholder for manual times
        return PrayerTime(
          fajr: manual['fajr'] ?? '--:--',
          sunrise: manual['sunrise'] ?? '--:--',
          dhuhr: manual['dhuhr'] ?? '--:--',
          asr: manual['asr'] ?? '--:--',
          maghrib: manual['maghrib'] ?? '--:--',
          isha: manual['isha'] ?? '--:--',
          date: DateTime.now().toString().split(' ').first,
          hijriDate: 'Manual Times',
        );
      }
    }

    // (#32) Use toStringAsFixed(1) for 10km precision — sufficient for prayer times
    final today = '${DateTime.now().toString().split(' ').first}'
        '_${latitude.toStringAsFixed(1)}_${longitude.toStringAsFixed(1)}';
    final cached = await _db.getPrayerTime(today);
    if (cached != null) return cached;

    // (#36) Pass calculation method from preferences
    final times = await _api.fetchToday(
      latitude: latitude,
      longitude: longitude,
      school: _prefs.calculationMethod,
    );
    await _db.savePrayerTime(times);
    return times;
  }
}

final prayerRepositoryProvider = Provider<PrayerRepository>((ref) {
  return PrayerRepository(
    ref.watch(prayerApiProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(appPreferencesProvider),
  );
});

// Version counter — increment when manual times are saved to trigger rebuild
class _VersionNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void increment() => state++;
}

final manualTimesVersionProvider = NotifierProvider<_VersionNotifier, int>(_VersionNotifier.new);

// Prayer times state provider — watches manualTimesVersion so it rebuilds on change
final prayerTimesProvider = FutureProvider.family<PrayerTime, (double, double)>((ref, coords) {
  ref.watch(manualTimesVersionProvider); // reactive dependency
  return ref.watch(prayerRepositoryProvider).getTodayTimes(
    latitude: coords.$1,
    longitude: coords.$2,
  );
});
