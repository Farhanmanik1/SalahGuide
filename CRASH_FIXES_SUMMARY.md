# App Crash Fixes - Complete Summary

## Issue Found
The app was crashing on startup immediately after the MainActivity initialized with:
```
E/AndroidRuntime: Unable to get provider com.google.android.gms.ads.MobileAdsInitProvider: 
java.lang.IllegalStateException: Missing application ID
```

## Root Cause Analysis
1. **google_mobile_ads: ^8.0.0** package was added to pubspec.yaml
2. The plugin uses a ContentProvider that auto-initializes on app startup
3. The ContentProvider requires an **AdMob Application ID** in AndroidManifest.xml
4. Without this metadata, the app crashes before any Dart code runs

## Fixes Applied

### 1. AndroidManifest.xml - Add AdMob Application ID
**File**: `android/app/src/main/AndroidManifest.xml`

Added metadata under the `<application>` tag:
```xml
<!-- AdMob App ID - required by google_mobile_ads plugin -->
<!-- TODO: Replace with your actual AdMob App ID from https://admob.google.com -->
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-3940256099942544~3347511713" />
```

**Explanation**: 
- The value uses Google's official test Application ID
- This works with the test ad unit IDs already in `ad_service.dart`
- For production, replace with your real AdMob App ID

### 2. lib/core/theme.dart - Fix Theme Toggle Logic
**File**: `lib/core/theme.dart` (lines 185-190)

**Before**:
```dart
void toggle() async {
  final prefs = ref.read(appPreferencesProvider);
  await prefs.setDarkMode(!prefs.darkMode);
  state = prefs.darkMode ? ThemeMode.light : ThemeMode.dark;  // INVERTED!
}
```

**After**:
```dart
Future<void> toggle() async {
  final prefs = ref.read(appPreferencesProvider);
  final newValue = !prefs.darkMode;
  await prefs.setDarkMode(newValue);
  state = newValue ? ThemeMode.dark : ThemeMode.light;  // CORRECT
}
```

**Explanation**:
- The ternary was inverted - would set light mode when dark mode was enabled
- Also made return type explicit (`Future<void>`) for clarity
- Store computed value to ensure consistency

### 3. lib/features/settings/settings_screen.dart - Fix Dark Mode Toggle
**File**: `lib/features/settings/settings_screen.dart` (lines 56-66)

**Before**:
```dart
onChanged: (v) async {
  await prefs.setDarkMode(v);
  ref.read(themeModeProvider.notifier).toggle();  // Not awaited!
},
```

**After**:
```dart
onChanged: (v) async {
  await ref.read(themeModeProvider.notifier).toggle();
},
```

**Explanation**:
- Now properly awaits the toggle() method
- Removed redundant `prefs.setDarkMode(v)` since toggle() handles it
- Ensures theme state is updated before UI rebuild

## Where AdMob is Used in the App

The google_mobile_ads package is used in multiple screens:

1. **BannerAdWidget** - Displays banner ads at the bottom of screens
   - Used on: HomeScreen, DiscoverScreen, LiveStreamScreen, EbookViewerScreen, QuranScreen, HadithScreen
   
2. **InterstitialAd** - Full-screen ads shown during certain transitions
   - Used in: MonetizationManager.forceShowPromoOrPaywall()

3. **AdService** - Manages ad initialization and configuration
   - Test ad unit IDs: `ca-app-pub-3940256099942544/...`

## Testing the Fix

To verify the crash is fixed:
1. Build the APK: `flutter build apk --debug`
2. Install on device: `adb install -r build/app/outputs/flutter-app/debug/app-debug.apk`
3. Run the app - it should now boot without crashing
4. Navigate to Settings > Dark Mode and toggle it - theme should change properly

## Next Steps

1. **Get Real AdMob App ID**: Create an AdMob account at https://admob.google.com
2. **Replace Test ID**: Update AndroidManifest.xml with your real Application ID
3. **Configure Ad Unit IDs**: Replace test ad unit IDs in `ad_service.dart` with your production IDs
4. **Test Ad Delivery**: Verify ads load and display correctly

## Files Modified

- `android/app/src/main/AndroidManifest.xml` ✅
- `lib/core/theme.dart` ✅
- `lib/features/settings/settings_screen.dart` ✅
