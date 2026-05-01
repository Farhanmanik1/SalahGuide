import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/subscription_models.dart';
import '../local/icon_storage.dart';
import 'dart:typed_data';
import 'package:installed_apps/installed_apps.dart';
import 'package:flutter/foundation.dart';
class BlockedApp {
  final String packageName;
  final String appName;
  final DateTime addedAt;

  BlockedApp({
    required this.packageName,
    required this.appName,
    required this.addedAt,
  });

  factory BlockedApp.fromJson(Map<String, dynamic> json) {
    return BlockedApp(
      packageName: json['packageName'] ?? '',
      appName: json['appName'] ?? '',
      addedAt: json['addedAt'] is Timestamp
          ? (json['addedAt'] as Timestamp).toDate()
          : DateTime.parse(json['addedAt'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() => {
    'packageName': packageName,
    'appName': appName,
    'addedAt': addedAt,
  };
}

class AppBlockingRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get max apps allowed for user based on plan
  int getMaxAppsAllowed(Plan plan) {
    switch (plan) {
      case Plan.free:
        return 2; // Hard limit for free users
      case Plan.pro:
      case Plan.family:
        return 999; // Unlimited (practical limit)
    }
  }

  /// Get list of blocked apps for user
  Future<List<BlockedApp>> getBlockedApps(String userId) async {
    try {
      debugPrint('[AppBlockingRepo] Fetching blocked apps for userId: $userId');
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('blocked_apps')
          .doc('list')
          .get()
          .timeout(const Duration(seconds: 10));

      if (!doc.exists) {
        debugPrint('[AppBlockingRepo] No blocked apps document found for userId: $userId');
        return [];
      }

      List<dynamic> appsData = doc.get('apps') ?? [];
      debugPrint('[AppBlockingRepo] Found ${appsData.length} blocked apps for userId: $userId');
      final result = appsData
          .map((app) => BlockedApp.fromJson(app as Map<String, dynamic>))
          .toList();

      for (var app in result) {
        debugPrint('[AppBlockingRepo] App: ${app.appName} (${app.packageName})');
      }

      return result;
    } catch (e) {
      debugPrint('[AppBlockingRepo] Error getting blocked apps: $e');
      return [];
    }
  }

  /// Add app to blocked list
  /// Returns: true if added, false if limit reached
  Future<bool> addBlockedApp({
    required String userId,
    required String packageName,
    required String appName,
    required Plan currentPlan,
  }) async {
    try {
      debugPrint('[AppBlockingRepo] Starting transaction to add $appName for userId: $userId');
      // (#30) Use transaction to prevent race conditions when checking max limits
      return await _firestore.runTransaction<bool>((transaction) async {
        final docRef = _firestore.collection('users').doc(userId).collection('blocked_apps').doc('list');
        debugPrint('[AppBlockingRepo] Reading blocked apps document for userId: $userId');
        final doc = await transaction.get(docRef);

        List<BlockedApp> currentApps = [];
        if (doc.exists) {
          final appsData = doc.get('apps') as List<dynamic>? ?? [];
          currentApps = appsData.map((app) => BlockedApp.fromJson(app as Map<String, dynamic>)).toList();
          debugPrint('[AppBlockingRepo] Found ${currentApps.length} existing apps');
        } else {
          debugPrint('[AppBlockingRepo] Blocked apps document does not exist, creating new');
        }

        int maxAllowed = getMaxAppsAllowed(currentPlan);
        debugPrint('[AppBlockingRepo] Max allowed: $maxAllowed, current count: ${currentApps.length}');
        if (currentApps.length >= maxAllowed) {
          debugPrint('[AppBlockingRepo] Limit reached, cannot add more apps');
          return false;
        }
        if (currentApps.any((app) => app.packageName == packageName)) {
          debugPrint('[AppBlockingRepo] App already in list, skipping');
          return false;
        }

        BlockedApp newApp = BlockedApp(
          packageName: packageName,
          appName: appName,
          addedAt: DateTime.now(),
        );
        currentApps.add(newApp);
        debugPrint('[AppBlockingRepo] Adding app: $appName ($packageName)');

        transaction.set(docRef, {
          'apps': currentApps.map((app) => app.toJson()).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
          'count': currentApps.length,
        });

        // Save icon to local storage
        try {
          final appInfo = await InstalledApps.getAppInfo(packageName);
          if (appInfo != null && appInfo.icon != null) {
            await IconStorage.saveIcon(packageName, Uint8List.fromList(appInfo.icon!));
          }
        } catch (e) {
          debugPrint('[AppBlockingRepo] Error saving local icon for $packageName: $e');
        }

        final activityRef = _firestore.collection('users').doc(userId).collection('activities').doc();
        transaction.set(activityRef, {
          'type': 'app_blocked_added',
          'appName': appName,
          'packageName': packageName,
          'timestamp': FieldValue.serverTimestamp(),
        });

        debugPrint('[AppBlockingRepo] Transaction committed successfully');
        return true;
      }).timeout(const Duration(seconds: 15));
    } catch (e) {
      debugPrint('[AppBlockingRepo] Error adding blocked app: $e');
      debugPrint('[AppBlockingRepo] Error type: ${e.runtimeType}');
      return false;
    }
  }

  /// Remove app from blocked list
  Future<bool> removeBlockedApp({
    required String userId,
    required String packageName,
  }) async {
    try {
      List<BlockedApp> currentApps = await getBlockedApps(userId);

      // Remove the app
      currentApps.removeWhere((app) => app.packageName == packageName);

      // Save to Firestore
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('blocked_apps')
          .doc('list')
          .set({
        'apps': currentApps.map((app) => app.toJson()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
        'count': currentApps.length,
      });

      // Log activity
      await _firestore.collection('users').doc(userId).collection('activities').add({
        'type': 'app_blocked_removed',
        'packageName': packageName,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Remove local icon
      await IconStorage.deleteIcon(packageName);

      return true;
    } catch (e) {
      debugPrint('Error removing blocked app: $e');
      return false;
    }
  }

  /// Get full phone lock status
  Future<bool> isFullPhoneLockEnabled(String userId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 10));

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data != null && data.containsKey('fullPhoneLock')) {
          return data['fullPhoneLock'] == true;
        }
      }
      return false;
    } catch (e) {
      debugPrint('Error getting full phone lock status: $e');
      return false;
    }
  }

  /// Enable/disable full phone lock
  /// Only available for PRO users
  Future<bool> setFullPhoneLock({
    required String userId,
    required bool enabled,
    required Plan currentPlan,
  }) async {
    try {
      // Only PRO/FAMILY users can use full phone lock
      if (currentPlan == Plan.free) {
        return false;
      }

      await _firestore.collection('users').doc(userId).update({
        'fullPhoneLock': enabled,
      });

      // Log activity
      await _firestore.collection('users').doc(userId).collection('activities').add({
        'type': 'full_phone_lock_' + (enabled ? 'enabled' : 'disabled'),
        'timestamp': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      debugPrint('Error setting full phone lock: $e');
      return false;
    }
  }

  /// Check if app is blocked
  /// Note: Full phone lock should only block during prayer times
  /// This is a simplified version - integrate with PrayerTimeProvider in production
  Future<bool> isAppBlocked({
    required String userId,
    required String packageName,
    required bool fullPhoneLockEnabled,
  }) async {
    // Check if app is in blocked list
    List<BlockedApp> blockedApps = await getBlockedApps(userId);
    bool isInBlockedList = blockedApps.any((app) => app.packageName == packageName);

    // If explicitly blocked, always block
    if (isInBlockedList) {
      return true;
    }

    // Full phone lock only blocks during prayer times (TODO: integrate PrayerTimeProvider)
    // For now, only return true if full phone lock is enabled
    // Production: Add check like `if (fullPhoneLockEnabled && isCurrentlyPrayerTime()) return true;`
    if (fullPhoneLockEnabled) {
      // TODO: Check if current time is within any prayer window
      // This requires integration with prayer time calculations
      return false; // Disabled for now to prevent constant lock
    }

    return false;
  }

  /// Get app blocking summary
  Future<Map<String, dynamic>> getAppBlockingSummary(String userId) async {
    try {
      List<BlockedApp> blockedApps = await getBlockedApps(userId);
      bool fullPhoneLock = await isFullPhoneLockEnabled(userId);

      return {
        'blockedAppCount': blockedApps.length,
        'blockedApps': blockedApps,
        'fullPhoneLockEnabled': fullPhoneLock,
        'apps': blockedApps.map((app) => {
          'packageName': app.packageName,
          'appName': app.appName,
          'addedAt': app.addedAt.toIso8601String(),
        }).toList(),
      };
    } catch (e) {
      return {
        'blockedAppCount': 0,
        'blockedApps': [],
        'fullPhoneLockEnabled': false,
        'apps': [],
      };
    }
  }
}

final appBlockingRepositoryProvider = Provider<AppBlockingRepository>((ref) {
  return AppBlockingRepository();
});

final blockedAppsProvider = FutureProvider.family<List<BlockedApp>, String>(
  (ref, userId) async {
    final repo = ref.watch(appBlockingRepositoryProvider);
    return repo.getBlockedApps(userId);
  },
);

final fullPhoneLockStatusProvider = FutureProvider.family<bool, String>(
  (ref, userId) async {
    final repo = ref.watch(appBlockingRepositoryProvider);
    return repo.isFullPhoneLockEnabled(userId);
  },
);

final appBlockingSummaryProvider = FutureProvider.family<Map<String, dynamic>, String>(
  (ref, userId) async {
    final repo = ref.watch(appBlockingRepositoryProvider);
    return repo.getAppBlockingSummary(userId);
  },
);
