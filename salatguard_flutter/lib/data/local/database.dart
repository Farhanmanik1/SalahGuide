import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../../domain/models/prayer_time.dart';
import '../../../core/constants.dart';

class AppDatabase {
  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), AppConstants.dbName);
    return openDatabase(
      path,
      version: 4,
      onCreate: (db, version) async {
        await _createPrayerTable(db);
        await _createQuranTable(db);
        await _createHadithTable(db);
        await _createJuzTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createQuranTable(db);
        if (oldVersion < 3) await _createHadithTable(db);
        if (oldVersion < 4) await _createJuzTable(db);
      },
    );
  }

  Future<void> _createPrayerTable(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS prayer_times (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      date TEXT UNIQUE,
      fajr TEXT,
      sunrise TEXT,
      dhuhr TEXT,
      asr TEXT,
      maghrib TEXT,
      isha TEXT,
      hijri_date TEXT
    )
  ''');

  Future<void> _createQuranTable(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS quran_cache (
      number    INTEGER PRIMARY KEY,
      meta_json TEXT NOT NULL,
      ayahs_json TEXT NOT NULL
    )
  ''');

  Future<void> _createHadithTable(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS hadith_cache (
      collection TEXT NOT NULL,
      hadith_id  INTEGER NOT NULL,
      data_json  TEXT NOT NULL,
      PRIMARY KEY (collection, hadith_id)
    )
  ''');

  Future<void> _createJuzTable(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS quran_juz_cache (
      juz_number INTEGER PRIMARY KEY,
      ayahs_json TEXT NOT NULL
    )
  ''');

  // ── Prayer Times ────────────────────────────────────────────────────────────

  Future<void> savePrayerTime(PrayerTime pt) async {
    final db = await database;
    await db.insert(
      'prayer_times',
      pt.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<PrayerTime?> getPrayerTime(String date) async {
    final db = await database;
    final rows = await db.query(
      'prayer_times',
      where: 'date = ?',
      whereArgs: [date],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PrayerTime.fromMap(rows.first);
  }

  // ── Quran Cache ─────────────────────────────────────────────────────────────

  Future<void> saveQuranSurah(int number, Map<String, dynamic> meta, List<Map<String, dynamic>> ayahs) async {
    final db = await database;
    await db.insert('quran_cache', {
      'number':     number,
      'meta_json':  jsonEncode(meta),
      'ayahs_json': jsonEncode(ayahs),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> getQuranSurah(int number) async {
    final db = await database;
    final rows = await db.query('quran_cache', where: 'number = ?', whereArgs: [number], limit: 1);
    if (rows.isEmpty) return null;
    return {
      'meta':  jsonDecode(rows.first['meta_json'] as String),
      'ayahs': jsonDecode(rows.first['ayahs_json'] as String),
    };
  }

  /// Returns the count of downloaded surahs (0–114)
  Future<int> getDownloadedSurahCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as cnt FROM quran_cache');
    return (result.first['cnt'] as int?) ?? 0;
  }

  Future<void> clearQuranCache() async {
    final db = await database;
    await db.delete('quran_cache');
    await db.delete('quran_juz_cache');
  }

  // ── Juz Cache ───────────────────────────────────────────────────────────────

  Future<void> saveQuranJuz(int juzNumber, List<Map<String, dynamic>> ayahs) async {
    final db = await database;
    await db.insert('quran_juz_cache', {
      'juz_number': juzNumber,
      'ayahs_json': jsonEncode(ayahs),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>?> getQuranJuz(int juzNumber) async {
    final db = await database;
    final rows = await db.query('quran_juz_cache', where: 'juz_number = ?', whereArgs: [juzNumber], limit: 1);
    if (rows.isEmpty) return null;
    final jsonList = jsonDecode(rows.first['ayahs_json'] as String) as List<dynamic>;
    return jsonList.cast<Map<String, dynamic>>();
  }

  // ── Hadith Cache ─────────────────────────────────────────────────────────────

  Future<void> saveHadith(String collection, int id, Map<String, dynamic> data) async {
    final db = await database;
    await db.insert('hadith_cache', {
      'collection': collection,
      'hadith_id':  id,
      'data_json':  jsonEncode(data),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> getHadith(String collection, int id) async {
    final db = await database;
    final rows = await db.query('hadith_cache',
      where: 'collection = ? AND hadith_id = ?', whereArgs: [collection, id], limit: 1);
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['data_json'] as String) as Map<String, dynamic>;
  }

  Future<int> getDownloadedHadithCount(String collection) async {
    final db = await database;
    final r = await db.rawQuery('SELECT COUNT(*) as cnt FROM hadith_cache WHERE collection = ?', [collection]);
    return (r.first['cnt'] as int?) ?? 0;
  }

  Future<List<Map<String, dynamic>>> getPagedHadiths(String collection, int offset, int limit) async {
    final db = await database;
    final rows = await db.query('hadith_cache',
      where: 'collection = ?', whereArgs: [collection],
      orderBy: 'hadith_id ASC', limit: limit, offset: offset);
    return rows.map((r) => jsonDecode(r['data_json'] as String) as Map<String, dynamic>).toList();
  }

  Future<void> clearHadithCache(String collection) async {
    final db = await database;
    await db.delete('hadith_cache', where: 'collection = ?', whereArgs: [collection]);
  }

  /// (#73) Clear all data on logout
  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('prayer_times');
    await db.delete('quran_cache');
    await db.delete('hadith_cache');
  }
}


final appDatabaseProvider = Provider<AppDatabase>((_) => AppDatabase());
