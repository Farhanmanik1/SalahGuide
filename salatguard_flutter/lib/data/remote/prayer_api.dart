import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../../domain/models/prayer_time.dart';

class PrayerApiService {
  final Dio _dio;
  static String get _apiKey => dotenv.env['ALADHAN_API_KEY'] ?? '';

  PrayerApiService() : _dio = Dio(BaseOptions(
    baseUrl: 'https://islamicapi.com',
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 20),
  ));

  Future<PrayerTime> fetchToday({
    required double latitude,
    required double longitude,
  }) async {
    final response = await _dio.get(
      '/api/v1/prayer-time/',
      queryParameters: {
        'lat':     latitude,
        'lon':     longitude,
        'school':  2,    // Hanafi (Asr by shadow = 2x)
        'method':  3,    // Muslim World League
        'api_key': _apiKey,
      },
    );

    final body = response.data as Map<String, dynamic>;
    if (body['code'] != 200 || body['status'] != 'success') {
      throw Exception(body['message'] ?? 'Failed to fetch prayer times');
    }

    final data = body['data'] as Map<String, dynamic>;
    return PrayerTime.fromIslamicApi(data);
  }
}

// Riverpod provider
final prayerApiProvider = Provider<PrayerApiService>((_) => PrayerApiService());
