import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/models/quran_model.dart';

class QuranApiService {
  final Dio _dio;

  QuranApiService() : _dio = Dio(BaseOptions(
    baseUrl: 'https://api.alquran.cloud/v1',
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 20),
  ));

  Future<List<SurahMeta>> fetchSurahList() async {
    final r = await _dio.get('/surah');
    final List<dynamic> data = r.data['data'];
    return data.map((j) => SurahMeta.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<QuranSurah> fetchSurah(int number) async {
    final arabicFuture = _dio.get('/surah/$number/quran-uthmani');
    final transFuture  = _dio.get('/surah/$number/en.ahmedraza');

    final results = await Future.wait([arabicFuture, transFuture]);
    final arabicData = results[0].data['data']['ayahs'] as List<dynamic>;
    final transData  = results[1].data['data']['ayahs'] as List<dynamic>;

    final surahMeta = SurahMeta.fromJson(
      results[0].data['data'] as Map<String, dynamic>
    );

    final ayahs = List.generate(arabicData.length, (i) {
      return AyahPair(
        numberInSurah: arabicData[i]['numberInSurah'] as int,
        arabic:        arabicData[i]['text'] as String,
        translation:   transData[i]['text'] as String,
      );
    });

    return QuranSurah(meta: surahMeta, ayahs: ayahs);
  }
}

final quranApiProvider = Provider<QuranApiService>((_) => QuranApiService());
