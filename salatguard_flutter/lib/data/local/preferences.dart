import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'dart:convert';

import '../../features/tasbih/models/custom_tasbih.dart';

class AppPreferences {
  final SharedPreferences _prefs;
  AppPreferences(this._prefs);

  // ── Tasbih ────────────────────────────────────────────────────────────────
  List<CustomTasbih> get customTasbihs {
    final raw = _prefs.getString('custom_tasbihs');
    if (raw == null) return [CustomTasbih(id: 'default', name: 'My Tasbih', target: 33, count: 0)];
    try {
      final List decoded = json.decode(raw);
      return decoded.map((e) => CustomTasbih.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [CustomTasbih(id: 'default', name: 'My Tasbih', target: 33, count: 0)];
    }
  }

  Future<void> saveCustomTasbihs(List<CustomTasbih> tasbihs) {
    return _prefs.setString('custom_tasbihs', json.encode(tasbihs.map((e) => e.toJson()).toList()));
  }

  String? get lastUsedTasbihId => _prefs.getString('last_used_tasbih_id');
  Future<void> saveLastUsedTasbihId(String id) => _prefs.setString('last_used_tasbih_id', id);

  // ── Font size (Quran) ─────────────────────────────────────────────────────
  double get quranFontSize => _prefs.getDouble('quran_font_size') ?? 22.0;
  Future<void> saveQuranFontSize(double size) => _prefs.setDouble('quran_font_size', size);

  // ── Last read Quran ───────────────────────────────────────────────────────
  int get lastSurahNumber => _prefs.getInt('last_surah') ?? 0;
  int get lastAyahNumber  => _prefs.getInt('last_ayah')  ?? 0;
  String get lastSurahName => _prefs.getString('last_surah_name') ?? '';
  Future<void> saveLastRead(int surah, int ayah, String name) async {
    await _prefs.setInt('last_surah', surah);
    await _prefs.setInt('last_ayah', ayah);
    await _prefs.setString('last_surah_name', name);
  }

  // ── Quran Bookmarks ───────────────────────────────────────────────────────
  Set<String> get bookmarks =>
      (_prefs.getStringList('bookmarks') ?? []).toSet();

  Future<void> toggleBookmark(String key) async {
    final current = bookmarks.toList();
    // Check if the bookmark exists (legacy format `key` or new format `key|...`)
    final existingIndex = current.indexWhere((b) => b == key || b.startsWith('$key|'));
    
    if (existingIndex >= 0) {
      current.removeAt(existingIndex);
    } else {
      current.add('$key|${DateTime.now().toIso8601String()}');
    }
    await _prefs.setStringList('bookmarks', current);
  }

  bool isBookmarked(String key) {
    return bookmarks.any((b) => b == key || b.startsWith('$key|'));
  }

  // ── Quran Streak ──────────────────────────────────────────────────────────
  int get quranStreak => _prefs.getInt('quran_streak') ?? 0;
  String get lastQuranReadDate => _prefs.getString('last_quran_read_date') ?? '';

  Future<void> syncQuranStreak(int streak, String date) async {
    await _prefs.setInt('quran_streak', streak);
    await _prefs.setString('last_quran_read_date', date);
  }

  /// Returns true if the streak was updated (to trigger backend sync)
  Future<bool> recordQuranRead() async {
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    final lastRead = lastQuranReadDate;
    
    if (lastRead == todayStr) return false;

    int currentStreak = quranStreak;
    if (lastRead.isNotEmpty) {
      try {
        final lastDate = DateTime.parse(lastRead);
        final today = DateTime.parse(todayStr);
        final diff = today.difference(lastDate).inDays;
        
        if (diff == 1) currentStreak++;
        else if (diff > 1) currentStreak = 1;
      } catch (_) {
        currentStreak = 1;
      }
    } else {
      currentStreak = 1;
    }

    await _prefs.setInt('quran_streak', currentStreak);
    await _prefs.setString('last_quran_read_date', todayStr);
    return true;
  }

  // ── Onboarding ────────────────────────────────────────────────────────────
  bool get onboardingDone => _prefs.getBool('onboarding_done') ?? false;
  Future<void> setOnboardingDone() => _prefs.setBool('onboarding_done', true);

  // ── Manual Prayer Times ───────────────────────────────────────────────────
  Map<String, String>? get manualTimes {
    final raw = _prefs.getString('manual_times');
    if (raw == null) return null;
    return Map<String, String>.from(json.decode(raw));
  }
  Future<void> saveManualTimes(Map<String, String> times) =>
      _prefs.setString('manual_times', json.encode(times));
  Future<void> clearManualTimes() => _prefs.remove('manual_times');
  bool get useManualTimes => _prefs.getBool('use_manual_times') ?? false;
  Future<void> setUseManualTimes(bool v) => _prefs.setBool('use_manual_times', v);

  // ── Prayer lock enabled ───────────────────────────────────────────────────
  bool get lockEnabled => _prefs.getBool('lock_enabled') ?? true;
  Future<void> setLockEnabled(bool v) => _prefs.setBool('lock_enabled', v);

  // ── Dark Mode ─────────────────────────────────────────────────────────────
  bool get darkMode => _prefs.getBool('dark_mode') ?? true;
  Future<void> setDarkMode(bool v) => _prefs.setBool('dark_mode', v);

  // ── (#74) Prayer Reminders ────────────────────────────────────────────────
  bool get prayerReminders => _prefs.getBool('prayer_reminders') ?? true;
  Future<void> setPrayerReminders(bool v) => _prefs.setBool('prayer_reminders', v);

  // ── (#75) Vibration ───────────────────────────────────────────────────────
  bool get vibrationEnabled => _prefs.getBool('vibration_enabled') ?? true;
  Future<void> setVibrationEnabled(bool v) => _prefs.setBool('vibration_enabled', v);

  // ── (#76) Calculation Method ──────────────────────────────────────────────
  int get calculationMethod => _prefs.getInt('calculation_method') ?? 1;
  Future<void> setCalculationMethod(int v) => _prefs.setInt('calculation_method', v);
}

// Riverpod providers
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Initialize via ProviderScope override in main.dart');
});

final appPreferencesProvider = Provider<AppPreferences>((ref) {
  return AppPreferences(ref.watch(sharedPreferencesProvider));
});
