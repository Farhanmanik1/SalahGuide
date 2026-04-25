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
      for (int i = 1; i <= 114; i++) {
        // Skip already-cached
        final cached = await db.getQuranSurah(i);
        if (cached != null) {
          state = QuranDownloadState(status: DownloadStatus.downloading, downloaded: i, total: 114);
          continue;
        }

        final surah = await api.fetchSurah(i);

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

        await db.saveQuranSurah(i, metaMap, ayahsList);

        state = QuranDownloadState(
          status: DownloadStatus.downloading,
          downloaded: i,
          total: 114,
        );

        // Small delay to avoid hammering the API
        await Future.delayed(const Duration(milliseconds: 120));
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

  QuranRepository(this._api, this._db);

  Future<List<SurahMeta>> getSurahList() => _api.fetchSurahList();

  Future<QuranSurah> getSurah(int number) async {
    // 1. In-memory cache
    if (_memCache.containsKey(number)) return _memCache[number]!;

    // 2. Local DB (offline cache)
    final cached = await _db.getQuranSurah(number);
    if (cached != null) {
      final surah = _surahFromMap(cached);
      _memCache[number] = surah;
      return surah;
    }

    // 3. Network
    final surah = await _api.fetchSurah(number);
    _memCache[number] = surah;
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

/// Whether the full Quran (114 surahs) is cached offline
final quranOfflineReadyProvider = FutureProvider<bool>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  final count = await db.getDownloadedSurahCount();
  return count >= 114;
});
