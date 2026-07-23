import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/quran_model.dart';
import '../remote/quran_api.dart';
import '../local/database.dart';

// ── Download State ────────────────────────────────────────────────────────────

enum DownloadStatus { idle, downloading, done, error }

class QuranDownloadState {
  final DownloadStatus status;
  final int downloaded;   // surahs saved so far
  final int total;        // 114
  final String? error;

  const QuranDownloadState({
    this.status = DownloadStatus.idle,
    this.downloaded = 0,
    this.total = 114,
    this.error,
  });

  double get progress => total == 0 ? 0 : downloaded / total;
  bool get isDone => status == DownloadStatus.done;
  bool get isDownloading => status == DownloadStatus.downloading;
}

class QuranDownloadNotifier extends Notifier<QuranDownloadState> {
  @override
  QuranDownloadState build() => const QuranDownloadState();

  Future<void> startDownload() async {
    if (state.isDownloading) return;

    final api = ref.read(quranApiProvider);
    final db  = ref.read(appDatabaseProvider);

    // Check how many already done
    final already = await db.getDownloadedSurahCount();
    if (already == 114) {
      state = const QuranDownloadState(status: DownloadStatus.done, downloaded: 114, total: 114);
      return;
    }

    state = QuranDownloadState(status: DownloadStatus.downloading, downloaded: already, total: 114);

    try {
      const batchSize = 5;
      for (int i = 1; i <= 114; i += batchSize) {
        final futures = <Future<void>>[];
        for (int j = 0; j < batchSize && (i + j) <= 114; j++) {
          final surahNum = i + j;
          futures.add(() async {
            // Skip already-cached
            final cached = await db.getQuranSurah(surahNum);
            if (cached != null) return;

            final surah = await api.fetchSurah(surahNum);

            // Serialise meta
            final metaMap = {
              'number': surah.meta.number,
              'name': surah.meta.name,
              'englishName': surah.meta.englishName,
              'englishNameTranslation': surah.meta.englishNameTranslation,
              'revelationType': surah.meta.revelationType,
            };
            final ayahsList = surah.ayahs.map((a) => {
              'numberInSurah': a.numberInSurah,
              'arabic': a.arabic,
              'translation': a.translation,
            }).toList();

            await db.saveQuranSurah(surahNum, metaMap, ayahsList);
          }());
        }
        
        // Wait for batch to complete
        await Future.wait(futures);

        state = QuranDownloadState(
          status: DownloadStatus.downloading,
          downloaded: (i + batchSize - 1).clamp(0, 114),
          total: 114,
        );

        // Small delay between batches to avoid hammering the API
        await Future.delayed(const Duration(milliseconds: 100));
      }

      state = const QuranDownloadState(status: DownloadStatus.done, downloaded: 114, total: 114);
    } catch (e) {
      state = QuranDownloadState(
        status: DownloadStatus.error,
        downloaded: state.downloaded,
        total: 114,
        error: e.toString(),
      );
    }
  }

  Future<void> deleteDownload() async {
    final db = ref.read(appDatabaseProvider);
    await db.clearQuranCache();
    state = const QuranDownloadState();
  }
}

final quranDownloadProvider =
    NotifierProvider<QuranDownloadNotifier, QuranDownloadState>(QuranDownloadNotifier.new);

// ── Repository ────────────────────────────────────────────────────────────────

class QuranRepository {
  final QuranApiService _api;
  final AppDatabase _db;
  final Map<int, QuranSurah> _memCache = {};
  final int _maxCacheSize = 5; // (#53) Bounded cache limit

  QuranRepository(this._api, this._db);

  Future<List<SurahMeta>> getSurahList() => _api.fetchSurahList();

  Future<QuranSurah> getSurah(int number) async {
    // 1. In-memory cache
    if (_memCache.containsKey(number)) {
      // LRU refresh (move to end)
      final surah = _memCache.remove(number)!;
      _memCache[number] = surah;
      return surah;
    }

    QuranSurah surah;
    // 2. Local DB (offline cache)
    final cached = await _db.getQuranSurah(number);
    if (cached != null) {
      surah = _surahFromMap(cached);
    } else {
      // 3. Network
      surah = await _api.fetchSurah(number);
    }

    // (#53) Enforce LRU cache limit
    _memCache[number] = surah;
    if (_memCache.length > _maxCacheSize) {
      // Remove oldest (first key)
      _memCache.remove(_memCache.keys.first);
    }

    return surah;
  }

  QuranSurah _surahFromMap(Map<String, dynamic> data) {
    final meta = data['meta'] as Map<String, dynamic>;
    final ayahsRaw = data['ayahs'] as List<dynamic>;
    return QuranSurah(
      meta: SurahMeta(
        number: meta['number'] as int,
        name: meta['name'] as String,
        englishName: meta['englishName'] as String,
        englishNameTranslation: meta['englishNameTranslation'] as String,
        revelationType: meta['revelationType'] as String,
      ),
      ayahs: ayahsRaw.map((a) {
        final m = a as Map<String, dynamic>;
        return AyahPair(
          numberInSurah: m['numberInSurah'] as int,
          arabic: m['arabic'] as String,
          translation: m['translation'] as String,
        );
      }).toList(),
    );
  }

  Future<QuranJuz> getJuz(int juzNumber) async {
    // 1. Local DB Cache
    final cached = await _db.getQuranJuz(juzNumber);
    if (cached != null) {
      final ayahs = cached.map((a) => JuzAyah(
        chapter: a['chapter'] as int,
        verse: a['verse'] as int,
        text: a['text'] as String,
      )).toList();
      return QuranJuz(juzNumber: juzNumber, ayahs: ayahs);
    }

    // 2. Network
    final juz = await _api.fetchJuz(juzNumber);
    
    // Save to DB
    final ayahsMap = juz.ayahs.map((a) => {
      'chapter': a.chapter,
      'verse': a.verse,
      'text': a.text,
    }).toList();
    await _db.saveQuranJuz(juzNumber, ayahsMap);

    return juz;
  }
}

final quranRepositoryProvider = Provider<QuranRepository>((ref) {
  return QuranRepository(ref.watch(quranApiProvider), ref.watch(appDatabaseProvider));
});

final surahListProvider = FutureProvider<List<SurahMeta>>((ref) {
  return ref.watch(quranRepositoryProvider).getSurahList();
});

final surahDetailProvider = FutureProvider.family<QuranSurah, int>((ref, number) {
  return ref.watch(quranRepositoryProvider).getSurah(number);
});

final juzDetailProvider = FutureProvider.family<QuranJuz, int>((ref, number) {
  return ref.watch(quranRepositoryProvider).getJuz(number);
});

/// Whether the full Quran (114 surahs) is cached offline
final quranOfflineReadyProvider = FutureProvider<bool>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  final count = await db.getDownloadedSurahCount();
  return count >= 114;
});
