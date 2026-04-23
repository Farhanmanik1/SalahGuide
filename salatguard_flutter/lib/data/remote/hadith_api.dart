import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HadithMeta {
  final String id;
  final String title;
  HadithMeta({required this.id, required this.title});
}

class HadithFull {
  final String id;
  final String title;
  final String arabic;
  final String english;
  final String reference;
  final String explanation;

  HadithFull({
    required this.id,
    required this.title,
    required this.arabic,
    required this.english,
    required this.reference,
    required this.explanation,
  });
}

class HadithApiService {
  final Dio _dio;
  HadithApiService() : _dio = Dio(BaseOptions(
    baseUrl: 'https://hadeethenc.com/api/v1',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  Future<List<HadithMeta>> fetchHadithList(int page) async {
    final res = await _dio.get('/hadeeths/list/', queryParameters: {
      'language': 'en',
      'category_id': '1', // 1 = Faith/Aqeedah, but we can just use this as a source of good hadiths
      'page': page,
      'per_page': 20,
    });
    
    final data = res.data['data'] as List;
    return data.map((j) => HadithMeta(
      id: j['id'].toString(),
      title: j['title'].toString(),
    )).toList();
  }

  Future<HadithFull> fetchHadithDetail(String id) async {
    final res = await _dio.get('/hadeeths/one/', queryParameters: {
      'language': 'en',
      'id': id,
    });
    
    final data = res.data;
    // The API returns Arabic text as well, but it might be slightly garbled in the main response.
    // However, hadeeth_intro_ar + hadeeth_ar contains the full arabic if needed, though they might be encoded weirdly.
    // For safety, we will use the English 'hadeeth' field, and if 'hadeeth_ar' exists we use it, otherwise fallback.
    return HadithFull(
      id: data['id'].toString(),
      title: data['title']?.toString() ?? '',
      english: data['hadeeth']?.toString() ?? '',
      arabic: data['hadeeth_ar']?.toString() ?? 'Arabic text not available',
      reference: data['attribution']?.toString() ?? '',
      explanation: data['explanation']?.toString() ?? '',
    );
  }
}

final hadithApiProvider = Provider((_) => HadithApiService());

final hadithListProvider = FutureProvider.family<List<HadithMeta>, int>((ref, page) {
  return ref.watch(hadithApiProvider).fetchHadithList(page);
});

final hadithDetailProvider = FutureProvider.family<HadithFull, String>((ref, id) {
  return ref.watch(hadithApiProvider).fetchHadithDetail(id);
});
