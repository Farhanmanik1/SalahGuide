import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../local/database.dart';

// ── Models ────────────────────────────────────────────────────────────────────

const kCollections = {
  'bukhari':  {'name': 'Sahih al-Bukhari',  'total': 7563, 'color': 0xFF4CAF50},
  'muslim':   {'name': 'Sahih Muslim',       'total': 3032, 'color': 0xFF2196F3},
  'abudawud': {'name': 'Sunan Abu Dawud',    'total': 3998, 'color': 0xFFFF9800},
  'ibnmajah': {'name': 'Sunan Ibn Majah',    'total': 4342, 'color': 0xFF9C27B0},
  'tirmidhi': {'name': 'Jami at-Tirmidhi',  'total': 3956, 'color': 0xFFE91E63},
};

class HadithItem {
  final int    id;
  final String collection;
  final String header;
  final String english;
  final String arabic;
  final String book;
  final String refno;
  final String chapter;

  const HadithItem({
    required this.id, required this.collection, required this.header,
    required this.english, required this.arabic, required this.book, required this.refno, required this.chapter,
  });

  factory HadithItem.fromJson(Map<String, dynamic> j, String collection) => HadithItem(
    id:         (j['id'] as num).toInt(),
    collection: collection,
    header:     (j['header'] as String?)?.trim() ?? '',
    english:    (j['hadith_english'] as String?)?.trim() ?? '',
    arabic:     (j['hadith_arabic'] as String?)?.trim() ?? '',
    book:       (j['book'] as String?)?.trim() ?? '',
    refno:      (j['refno'] as String?)?.trim() ?? '',
    chapter:    (j['chapterName'] as String?)?.trim() ?? '',
  );

  Map<String, dynamic> toMap() => {
    'id': id, 'collection': collection, 'header': header,
    'hadith_english': english, 'hadith_arabic': arabic, 'book': book, 'refno': refno, 'chapterName': chapter,
  };
}

// ── Download State ────────────────────────────────────────────────────────────

enum HadithDlStatus { idle, downloading, done, error }

class HadithDlState {
  final HadithDlStatus status;
  final int downloaded, total;
  final String? error;
  const HadithDlState({this.status = HadithDlStatus.idle, this.downloaded = 0, this.total = 0, this.error});
  double get progress => total == 0 ? 0 : downloaded / total;
  bool get isDone => status == HadithDlStatus.done;
  bool get isDownloading => status == HadithDlStatus.downloading;
}

class HadithDownloadNotifier extends Notifier<HadithDlState> {
  final String _collection;
  HadithDownloadNotifier(this._collection);

  @override
  HadithDlState build() => const HadithDlState();

  Future<void> start() async {
    if (state.isDownloading) return;
    final db    = ref.read(appDatabaseProvider);
    final api   = ref.read(hadithApiProvider);
    final total = (kCollections[_collection]!['total'] as int);

    final already = await db.getDownloadedHadithCount(_collection);
    if (already >= total) {
      state = HadithDlState(status: HadithDlStatus.done, downloaded: total, total: total);
      return;
    }

    state = HadithDlState(status: HadithDlStatus.downloading, downloaded: already, total: total);

    try {
      const batchSize = 10;
      for (int i = already + 1; i <= total; i += batchSize) {
        final futures = <Future<void>>[];
        for (int j = 0; j < batchSize && (i + j) <= total; j++) {
          final hadithId = i + j;
          futures.add(() async {
            // Check cache
            final cached = await db.getHadith(_collection, hadithId);
            if (cached != null) return;
            
            final h = await api.fetchOne(_collection, hadithId);
            await db.saveHadith(_collection, hadithId, h.toMap());
          }());
        }
        
        await Future.wait(futures);
        
        state = HadithDlState(
          status: HadithDlStatus.downloading, 
          downloaded: (i + batchSize - 1).clamp(0, total), 
          total: total
        );
        
        await Future.delayed(const Duration(milliseconds: 50));
      }
      state = HadithDlState(status: HadithDlStatus.done, downloaded: total, total: total);
    } catch (e) {
      state = HadithDlState(status: HadithDlStatus.error, downloaded: state.downloaded, total: total, error: e.toString());
    }
  }

  Future<void> delete() async {
    await ref.read(appDatabaseProvider).clearHadithCache(_collection);
    state = const HadithDlState();
  }
}

// One provider per collection key
final _dlProviders = <String, NotifierProvider<HadithDownloadNotifier, HadithDlState>>{};

NotifierProvider<HadithDownloadNotifier, HadithDlState> hadithDownloadProvider(String collection) {
  return _dlProviders.putIfAbsent(collection,
    () => NotifierProvider<HadithDownloadNotifier, HadithDlState>(() => HadithDownloadNotifier(collection)));
}

// ── API Service ───────────────────────────────────────────────────────────────

class HadithApiService {
  final Dio _dio;
  final AppDatabase _db;

  HadithApiService(this._db) : _dio = Dio(BaseOptions(
    baseUrl: 'https://hadithapi.pages.dev/api',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  Future<HadithItem> fetchOne(String collection, int id) async {
    // 1. Check offline cache
    final cached = await _db.getHadith(collection, id);
    if (cached != null) return HadithItem.fromJson(cached, collection);
    // 2. Fetch from network
    final r = await _dio.get('/$collection/$id');
    final data = r.data as Map<String, dynamic>;
    return HadithItem.fromJson(data, collection);
  }

  /// Returns one page of hadiths (25 per page).
  /// Uses local DB if downloaded, falls back to network sequentially.
  Future<List<HadithItem>> fetchPage(String collection, int page) async {
    const perPage = 25;
    final offset = (page - 1) * perPage;
    final total = kCollections[collection]!['total'] as int;
    final end = (offset + perPage).clamp(0, total);

    // If this page is fully in DB, serve from there
    final dbRows = await _db.getPagedHadiths(collection, offset, perPage);
    if (dbRows.length == perPage || (dbRows.isNotEmpty && offset + dbRows.length >= total)) {
      return dbRows.map((d) => HadithItem.fromJson(d, collection)).toList();
    }

    // Network: fetch page's hadith IDs in parallel batches of 5
    final ids = List.generate(end - offset, (i) => offset + i + 1);
    final results = <HadithItem>[];
    for (int i = 0; i < ids.length; i += 5) {
      final batch = ids.sublist(i, (i + 5).clamp(0, ids.length));
      final fetched = await Future.wait(batch.map((id) => fetchOne(collection, id)));
      results.addAll(fetched);
    }
    return results;
  }
}

final hadithApiProvider = Provider<HadithApiService>((ref) =>
    HadithApiService(ref.watch(appDatabaseProvider)));

// ─── Riverpod providers ───────────────────────────────────────────────────────

class PageKey { final String col; final int page; const PageKey(this.col, this.page); @override bool operator==(o) => o is PageKey && o.col == col && o.page == page; @override int get hashCode => Object.hash(col, page); }

final hadithPageProvider = FutureProvider.family<List<HadithItem>, PageKey>((ref, key) {
  return ref.watch(hadithApiProvider).fetchPage(key.col, key.page);
});

final hadithDetailProvider2 = FutureProvider.family<HadithItem, ({String col, int id})>((ref, args) {
  return ref.watch(hadithApiProvider).fetchOne(args.col, args.id);
});

final hadithOfflineCountProvider = FutureProvider.family<int, String>((ref, col) {
  return ref.watch(appDatabaseProvider).getDownloadedHadithCount(col);
});

// Keep legacy provider for detail screen compatibility
final hadithDetailProvider = FutureProvider.family<HadithItem, String>((ref, compositeId) {
  final parts = compositeId.split(':');
  final col = parts[0];
  final id  = int.parse(parts[1]);
  return ref.watch(hadithApiProvider).fetchOne(col, id);
});
