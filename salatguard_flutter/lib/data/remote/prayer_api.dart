import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/models/prayer_time.dart';

class PrayerApiService {
  final Dio _dio;

  PrayerApiService() : _dio = Dio(BaseOptions(
    baseUrl: 'https://api.aladhan.com/v1',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  Future<PrayerTime> fetchToday({
    required double latitude,
    required double longitude,
    int method = 12,
  }) async {
    final today = DateTime.now();
    final dateStr = '${today.day.toString().padLeft(2, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-${today.year}';

    final response = await _dio.get(
      '/timings/$dateStr',
      queryParameters: {
        'latitude': latitude,
        'longitude': longitude,
        'method': method,
      },
    );

    final data = response.data['data'] as Map<String, dynamic>;
    return PrayerTime.fromJson(data);
  }
}

// Riverpod provider
final prayerApiProvider = Provider<PrayerApiService>((_) => PrayerApiService());
