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
      version: AppConstants.dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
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
      },
    );
  }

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
}

final appDatabaseProvider = Provider<AppDatabase>((_) => AppDatabase());
