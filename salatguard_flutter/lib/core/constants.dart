import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  // ── IslamicAPI ────────────────────────────────────────────────────────────
  static String get islamicApiKey => dotenv.env['ISLAMIC_API_KEY'] ?? '';
  static const String islamicApiBase = 'https://api.islamicapi.com/v1';

  // ── AlQuran Cloud ─────────────────────────────────────────────────────────
  static const String quranApiBase   = 'https://api.alquran.cloud/v1';
  static const String quranArabic    = 'quran-uthmani';
  static const String quranTranslation = 'en.ahmedraza';  // Kanzul Iman — Ahle Sunnat

  // ── Aladhan Prayer Times API ───────────────────────────────────────────────
  static const String prayerApiBase  = 'https://api.aladhan.com/v1';

  // ── DB ────────────────────────────────────────────────────────────────────
  static const String dbName    = 'salatguard.db';
  static const int    dbVersion = 2;
}
