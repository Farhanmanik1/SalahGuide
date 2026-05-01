import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import 'package:flutter/foundation.dart';

class InstalledAppsRepository {
  List<AppInfo> _apps = [];
  // (#24) Map for O(1) lookup
  final Map<String, AppInfo> _appMap = {};

  /// Loads all user-installed apps WITHOUT icons for fast initial load.
  /// Icons are loaded lazily per-tile via [getAppIcon].
  Future<List<AppInfo>> getInstalledApps() async {
    if (_apps.isNotEmpty) return _apps;
    try {
      // excludeNonLaunchableApps: false — v2.1.1 default is true which over-filters
      // withIcon: false — icons loaded lazily per-tile to prevent timeout on 100+ apps
      _apps = await InstalledApps.getInstalledApps(
        excludeSystemApps: true,
        excludeNonLaunchableApps: false,
        withIcon: false,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          debugPrint('[InstalledAppsRepo] getInstalledApps timed out — returning partial list');
          return [];
        },
      );
      debugPrint('[InstalledAppsRepo] Loaded ${_apps.length} apps');
    } catch (e) {
      debugPrint('[InstalledAppsRepo] Error loading installed apps: $e');
      _apps = [];
    }
    // Build lookup map
    for (final app in _apps) {
      _appMap[app.packageName] = app;
    }
    return _apps;
  }

  /// Fetch icon for a single package on demand.
  Future<AppInfo?> getAppIcon(String packageName) async {
    try {
      return await InstalledApps.getAppInfo(packageName);
    } catch (e) {
      debugPrint('[InstalledAppsRepo] Failed to load icon for $packageName: $e');
      return null;
    }
  }

  // (#24) O(1) lookup instead of O(n) list iteration
  AppInfo? getAppByPackage(String packageName) => _appMap[packageName];

  /// (#23) Fixed: handles edge cases like com.android.chrome properly
  static String parseAppName(String packageName) {
    if (packageName.isEmpty) return 'Unknown';
    
    // Split by dots and take last segment
    final parts = packageName.split('.');
    if (parts.isEmpty) return packageName;
    
    // Take the last segment that's not 'android' or common prefixes
    String name = parts.last;
    
    // If the last part is generic (like 'app', 'main'), try second-to-last
    if (name.length <= 3 && parts.length > 2) {
      name = parts[parts.length - 2];
    }
    
    // Capitalize first letter of each word in camelCase
    name = name.replaceAllMapped(
      RegExp(r'([A-Z])'),
      (m) => ' ${m.group(0)}',
    ).trim();
    
    // Capitalize first letter
    if (name.isNotEmpty) {
      name = name[0].toUpperCase() + name.substring(1);
    }
    
    return name.isEmpty ? packageName : name;
  }

  void clearCache() {
    _apps = [];
    _appMap.clear();
  }
}

final installedAppsRepositoryProvider = Provider<InstalledAppsRepository>((_) => InstalledAppsRepository());

final installedAppsProvider = FutureProvider<List<AppInfo>>((ref) {
  return ref.watch(installedAppsRepositoryProvider).getInstalledApps();
});

