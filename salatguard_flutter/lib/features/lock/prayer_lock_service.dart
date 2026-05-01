import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import '../../data/local/preferences.dart';

class PrayerLockService {
  static const _channel = MethodChannel('com.example.salatguard_flutter/app_lock');

  Future<bool> start({
    required AppPreferences prefs,
    required String fajr,
    required String dhuhr,
    required String asr,
    required String maghrib,
    required String isha,
    required List<String> blockedApps,
    required bool fullPhoneLock,
  }) async {
    if (!prefs.lockEnabled) {
      await stop();
      return true;
    }

    try {
      final success = await _channel.invokeMethod<bool>('startService', {
        'fajr': fajr,
        'dhuhr': dhuhr,
        'asr': asr,
        'maghrib': maghrib,
        'isha': isha,
        'blockedApps': blockedApps,
        'fullPhoneLock': fullPhoneLock,
      });
      // (#17) Don't silently swallow errors, verify native service started
      if (success != true) {
        debugPrint('Native prayer lock service failed to start or returned false.');
        return false;
      }
      return true;
    } on PlatformException catch (e) {
      debugPrint('PlatformException starting prayer lock service: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('Error starting prayer lock service: $e');
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod('stopService');
    } catch (e) {
      debugPrint('Error stopping prayer lock service: $e');
    }
  }
}

final prayerLockServiceProvider = Provider<PrayerLockService>((_) => PrayerLockService());
