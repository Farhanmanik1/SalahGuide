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
    final arabicFuture = _dio.get('https://cdn.jsdelivr.net/gh/fawazahmed0/quran-api@1/editions/ara-quranindopak/$number.json');
    final transFuture  = _dio.get('/surah/$number/en.ahmedraza');

    final results = await Future.wait([arabicFuture, transFuture]);
    final arabicData = results[0].data['chapter'] as List<dynamic>;
    final transData  = results[1].data['data']['ayahs'] as List<dynamic>;

    final surahMeta = SurahMeta.fromJson(
      results[1].data['data'] as Map<String, dynamic>
    );

    final ayahs = List.generate(arabicData.length, (i) {
      // Ensure we don't crash if length mismatches, though they should be 1:1
      final arabicText = arabicData[i]['text'] as String;
      final transText = i < transData.length ? transData[i]['text'] as String : "";
      
      return AyahPair(
        numberInSurah: arabicData[i]['verse'] as int,
        arabic:        arabicText,
        translation:   transText,
      );
    });

    return QuranSurah(meta: surahMeta, ayahs: ayahs);
  }
  Future<QuranJuz> fetchJuz(int number) async {
    final response = await _dio.get('https://cdn.jsdelivr.net/gh/fawazahmed0/quran-api@1/editions/ara-quranindopak/juzs/$number.json');
    final data = response.data['juzs'] as List<dynamic>;
    
    final ayahs = data.map((j) => JuzAyah.fromJson(j as Map<String, dynamic>)).toList();
    return QuranJuz(juzNumber: number, ayahs: ayahs);
  }
}

final quranApiProvider = Provider<QuranApiService>((_) => QuranApiService());
