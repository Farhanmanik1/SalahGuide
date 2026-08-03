import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

final forceUpdateProvider = FutureProvider<bool>((ref) async {
  try {
    // 1. Get current app version
    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version;

    // 2. Get minimum required version from Firestore
    final docSnapshot = await FirebaseFirestore.instance
        .collection('config')
        .doc('app')
        .get();

    if (!docSnapshot.exists) {
      // If config doesn't exist, don't force update
      return false;
    }

    final data = docSnapshot.data() as Map<String, dynamic>;
    final minVersion = data['minimum_version'] as String?;

    if (minVersion == null || minVersion.isEmpty) {
      return false;
    }

    // 3. Compare versions
    return _isUpdateRequired(currentVersion, minVersion);
  } catch (e) {
    debugPrint('Error checking force update: $e');
    // On error (e.g. no internet), we probably shouldn't block the app unless strictly required.
    // Let them proceed for now.
    return false;
  }
});

/// Returns true if currentVersion is strictly less than minVersion
bool _isUpdateRequired(String currentVersion, String minVersion) {
  // E.g., '1.0.4' vs '1.1.0'
  final currentParts = currentVersion.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  final minParts = minVersion.split('.').map((e) => int.tryParse(e) ?? 0).toList();

  // Normalize lengths in case one has fewer parts (e.g. 1.0 vs 1.0.0)
  final maxLength = currentParts.length > minParts.length ? currentParts.length : minParts.length;
  while (currentParts.length < maxLength) currentParts.add(0);
  while (minParts.length < maxLength) minParts.add(0);

  for (int i = 0; i < maxLength; i++) {
    if (currentParts[i] < minParts[i]) {
      return true; // current is less than min, update required
    }
    if (currentParts[i] > minParts[i]) {
      return false; // current is greater, no update required
    }
  }

  // Exact match
  return false;
}
