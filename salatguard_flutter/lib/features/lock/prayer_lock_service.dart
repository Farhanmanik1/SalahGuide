import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:flutter/services.dart';
import '../../data/local/preferences.dart';

class PrayerLockService {
  static const _channel = MethodChannel('com.example.salatguard_flutter/app_lock');

  Future<void> start({
    required AppPreferences prefs,
    required String fajr,
    required String dhuhr,
    required String asr,
    required String maghrib,
    required String isha,
  }) async {
    if (!prefs.lockEnabled) {
      await stop();
      return;
    }

    try {
      await _channel.invokeMethod('startService', {
        'fajr': fajr,
        'dhuhr': dhuhr,
        'asr': asr,
        'maghrib': maghrib,
        'isha': isha,
      });
    } catch (e) {
      // Ignore start errors (like if permission denied)
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod('stopService');
    } catch (_) {}
  }
}

final prayerLockServiceProvider = Provider<PrayerLockService>((_) => PrayerLockService());
