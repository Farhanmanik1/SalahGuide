import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/auth_repository.dart';

// ── Bookmark Model ────────────────────────────────────────────────────────────

class QuranBookmark {
  final int surah;
  final int ayah;
  final DateTime savedAt;

  QuranBookmark({required this.surah, required this.ayah, required this.savedAt});

  factory QuranBookmark.fromMap(Map<String, dynamic> m) => QuranBookmark(
    surah: m['surah'] as int,
    ayah: m['ayah'] as int,
    savedAt: (m['savedAt'] as Timestamp).toDate(),
  );

  Map<String, dynamic> toMap() => {
    'surah': surah,
    'ayah': ayah,
    'savedAt': Timestamp.fromDate(savedAt),
  };

  String get id => '$surah:$ayah';
}

class HadithBookmark {
  final String collection;
  final int hadithId;
  final DateTime savedAt;

  HadithBookmark({required this.collection, required this.hadithId, required this.savedAt});

  factory HadithBookmark.fromMap(Map<String, dynamic> m) => HadithBookmark(
    collection: m['collection'] as String,
    hadithId: m['hadithId'] as int,
    savedAt: (m['savedAt'] as Timestamp).toDate(),
  );

  Map<String, dynamic> toMap() => {
    'collection': collection,
    'hadithId': hadithId,
    'savedAt': Timestamp.fromDate(savedAt),
  };

  String get id => '$collection:$hadithId';
}

// ── Sync Repository ───────────────────────────────────────────────────────────

class SyncRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _uid => _auth.currentUser?.uid;

  bool get isLoggedIn => _uid != null;

  // ── Base refs ─────────────────────────────────────────────────────────────

  CollectionReference<Map<String, dynamic>> get _quranBookmarks =>
      _db.collection('users').doc(_uid).collection('quran_bookmarks');

  CollectionReference<Map<String, dynamic>> get _hadithBookmarks =>
      _db.collection('users').doc(_uid).collection('hadith_bookmarks');

  // ── Stats (Streak) & FCM ──────────────────────────────────────────────────
  
  Future<void> syncFcmToken(String token) async {
    if (!isLoggedIn) return;
    await _db.collection('users').doc(_uid).set({
      'fcmToken': token,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> syncQuranStreak(int streak, String date) async {
    if (!isLoggedIn) return;
    await _db.collection('users').doc(_uid).set({
      'quranStreak': streak,
      'lastQuranReadDate': date,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>?> fetchQuranStreak() async {
    if (!isLoggedIn) return null;
    final doc = await _db.collection('users').doc(_uid).get();
    if (doc.exists) return doc.data();
    return null;
  }

  // ── Quran Bookmarks ───────────────────────────────────────────────────────

  Future<void> addQuranBookmark(int surah, int ayah) async {
    if (!isLoggedIn) return;
    final bm = QuranBookmark(surah: surah, ayah: ayah, savedAt: DateTime.now());
    await _quranBookmarks.doc(bm.id).set(bm.toMap());
  }

  Future<void> removeQuranBookmark(int surah, int ayah) async {
    if (!isLoggedIn) return;
    await _quranBookmarks.doc('$surah:$ayah').delete();
  }

  Stream<List<QuranBookmark>> watchQuranBookmarks() {
    if (!isLoggedIn) return const Stream.empty();
    return _quranBookmarks.orderBy('savedAt', descending: true).snapshots().map(
      (s) => s.docs.map((d) => QuranBookmark.fromMap(d.data())).toList(),
    );
  }

  Future<bool> isQuranBookmarked(int surah, int ayah) async {
    if (!isLoggedIn) return false;
    final doc = await _quranBookmarks.doc('$surah:$ayah').get();
    return doc.exists;
  }

  // ── Hadith Bookmarks ──────────────────────────────────────────────────────

  Future<void> addHadithBookmark(String collection, int hadithId) async {
    if (!isLoggedIn) return;
    final bm = HadithBookmark(collection: collection, hadithId: hadithId, savedAt: DateTime.now());
    await _hadithBookmarks.doc(bm.id).set(bm.toMap());
  }

  Future<void> removeHadithBookmark(String collection, int hadithId) async {
    if (!isLoggedIn) return;
    await _hadithBookmarks.doc('$collection:$hadithId').delete();
  }

  Stream<List<HadithBookmark>> watchHadithBookmarks() {
    if (!isLoggedIn) return const Stream.empty();
    return _hadithBookmarks.orderBy('savedAt', descending: true).snapshots().map(
      (s) => s.docs.map((d) => HadithBookmark.fromMap(d.data())).toList(),
    );
  }

  Future<bool> isHadithBookmarked(String collection, int hadithId) async {
    if (!isLoggedIn) return false;
    final doc = await _hadithBookmarks.doc('$collection:$hadithId').get();
    return doc.exists;
  }
}

// ── Providers ─────────────────────────────────────────────────────────────────

final syncRepositoryProvider = Provider<SyncRepository>((ref) => SyncRepository());

final quranBookmarksProvider = StreamProvider<List<QuranBookmark>>((ref) {
  // Re-evaluate when auth state changes
  ref.watch(authStateProvider);
  return ref.watch(syncRepositoryProvider).watchQuranBookmarks();
});

final hadithBookmarksProvider = StreamProvider<List<HadithBookmark>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(syncRepositoryProvider).watchHadithBookmarks();
});

// Per-ayah bookmark state (used in reader screen)
final quranBookmarkStateProvider = FutureProvider.family<bool, ({int surah, int ayah})>((ref, args) {
  ref.watch(quranBookmarksProvider); // re-check when list changes
  return ref.watch(syncRepositoryProvider).isQuranBookmarked(args.surah, args.ayah);
});

// Per-hadith bookmark state
final hadithBookmarkStateProvider = FutureProvider.family<bool, ({String collection, int id})>((ref, args) {
  ref.watch(hadithBookmarksProvider);
  return ref.watch(syncRepositoryProvider).isHadithBookmarked(args.collection, args.id);
});
