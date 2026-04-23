import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/quran_model.dart';
import '../remote/quran_api.dart';

class QuranRepository {
  final QuranApiService _api;
  final Map<int, QuranSurah> _cache = {};

  QuranRepository(this._api);

  Future<List<SurahMeta>> getSurahList() => _api.fetchSurahList();

  Future<QuranSurah> getSurah(int number) async {
    if (_cache.containsKey(number)) return _cache[number]!;
    final surah = await _api.fetchSurah(number);
    _cache[number] = surah;
    return surah;
  }
}

final quranRepositoryProvider = Provider<QuranRepository>((ref) {
  return QuranRepository(ref.watch(quranApiProvider));
});

final surahListProvider = FutureProvider<List<SurahMeta>>((ref) {
  return ref.watch(quranRepositoryProvider).getSurahList();
});

final surahDetailProvider = FutureProvider.family<QuranSurah, int>((ref, number) {
  return ref.watch(quranRepositoryProvider).getSurah(number);
});
