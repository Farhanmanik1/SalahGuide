import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/models/prayer_time.dart';

class PrayerApiService {
  final Dio _dio;
  static const _apiKey = 'DndnZPqMpetrGs2m4k1QYoRZQ01bJPDSGTQgB1wcK0aA9OrI';

  PrayerApiService() : _dio = Dio(BaseOptions(
    baseUrl: 'https://muslimsalat.com',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  /// Convert "4:59 am" → "04:59" (24h format)
  static String _to24h(String time12) {
    final clean = time12.trim().toLowerCase();
    final isPM = clean.endsWith('pm');
    final parts = clean.replaceAll(RegExp(r'[ap]m'), '').trim().split(':');
    var h = int.tryParse(parts[0].trim()) ?? 0;
    final m = int.tryParse(parts.length > 1 ? parts[1].trim() : '0') ?? 0;
    if (isPM && h != 12) h += 12;
    if (!isPM && h == 12) h = 0;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  Future<PrayerTime> fetchToday({
    required double latitude,
    required double longitude,
    int method = 3, // Karachi (Hanafi) — default for Indian subcontinent
  }) async {
    final response = await _dio.get(
      '/$latitude,$longitude/daily.json',
      queryParameters: {'key': _apiKey},
    );

    final data = response.data;

    // Check API status
    if (data['status_valid'] != 1) {
      throw Exception(data['status_error']?['invalid_query'] ?? 'Failed to fetch prayer times');
    }

    final item = (data['items'] as List).first as Map<String, dynamic>;
    final city = data['city'] ?? '';
    final country = data['country'] ?? '';
    final title = city.isNotEmpty ? '$city, $country' : 'Your Location';

    return PrayerTime(
      fajr:     _to24h(item['fajr'] ?? ''),
      sunrise:  _to24h(item['shurooq'] ?? ''),
      dhuhr:    _to24h(item['dhuhr'] ?? ''),
      asr:      _to24h(item['asr'] ?? ''),
      maghrib:  _to24h(item['maghrib'] ?? ''),
      isha:     _to24h(item['isha'] ?? ''),
      date:     item['date_for'] ?? '',
      hijriDate: title, // Use city name as subtitle since this API doesn't give Hijri
    );
  }
}

// Riverpod provider
final prayerApiProvider = Provider<PrayerApiService>((_) => PrayerApiService());
