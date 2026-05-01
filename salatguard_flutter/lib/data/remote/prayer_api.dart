import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants.dart';
import '../../domain/models/prayer_time.dart';

class PrayerApiService {
  final Dio _dio = Dio();

  /// (#36) Accept calculation method parameter instead of hardcoding school=1
  Future<PrayerTime> fetchToday({
    required double latitude,
    required double longitude,
    int school = 1,
  }) async {
    final today = DateTime.now();
    final response = await _dio.get(
      '${AppConstants.prayerApiBase}/timings/${today.day}-${today.month}-${today.year}',
      queryParameters: {
        'latitude': latitude,
        'longitude': longitude,
        'method': 2,
        'school': school,
      },
    );

    final data = response.data['data'];
    final timings = data['timings'];
    final hijri = data['date']['hijri'];

    return PrayerTime(
      fajr: timings['Fajr'],
      sunrise: timings['Sunrise'],
      dhuhr: timings['Dhuhr'],
      asr: timings['Asr'],
      maghrib: timings['Maghrib'],
      isha: timings['Isha'],
      date: data['date']['gregorian']['date'],
      hijriDate: '${hijri['day']} ${hijri['month']['en']} ${hijri['year']}',
    );
  }
}

final prayerApiProvider = Provider<PrayerApiService>((_) => PrayerApiService());
