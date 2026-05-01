# SalatGuard App 🕌

## Overview

**SalatGuard** is an Islamic digital wellbeing app designed to help Muslims maintain focus and dedication during the 5 daily prayer times. The app automatically locks distracting applications during Azan (prayer call) times and keeps them locked for the duration of each prayer prayer, with an emergency bypass for genuine emergencies.

## Vision

To foster spiritual discipline and digital wellness by creating a mindful barrier between daily distractions and the sacred moments of Islamic prayer, enabling users to disconnect from their devices and reconnect with their faith.

---

## Key Features

### 1. **Automatic Prayer Time Detection**
- Fetches accurate daily prayer times using the **Aladhan API**
- Supports multiple calculation methods (Karachi method by default)
- Caches prayer times locally for offline use
- Daily automatic sync via WorkManager

### 2. **Smart App Locking System**
- Locks specified distracting apps (social media, games, messaging) during prayer times
- Uses `UsageStatsManager` for accurate foreground app detection
- Runs as a foreground service with minimal battery impact
- Non-intrusive: No AccessibilityService required (Google Play compliant)

### 3. **Automatic Lock & Timer Management**
- Locks activate automatically at Azan time
- Per-prayer duration timers run automatically
- No manual verification required
- Smooth countdown display with remaining time

### 4. **Smart Prayer Duration Timer**
Customizable lock duration per prayer:
- **Fajr**: 10 minutes
- **Dhuhr**: 15 minutes
- **Asr**: 10 minutes
- **Maghrib**: 7 minutes
- **Isha**: 15 minutes

### 5. **Emergency Bypass**
- Passcode-protected emergency unlock for genuine emergencies
- Secure and auditable access pattern

### 6. **Location-Based Prayer Times**
- Automatic GPS location detection
- Falls back to cached location for offline scenarios
- Supports any location worldwide with Aladhan API

### 7. **Notification System**
- Firebase Cloud Messaging integration for push notifications
- Real-time prayer reminders
- Customizable notification settings

### 8. **Dark Mode Support**
- Full dark theme implementation
- Material Design 3 compliance
- Eye-friendly UI for all lighting conditions

---

## Technical Architecture

### Technology Stack

| Component | Technology |
|-----------|-----------|
| **Languages** | Kotlin (Android), Dart (Flutter) |
| **UI Framework** | Jetpack Compose (Android), Flutter Material 3 |
| **State Management** | MVVM + Hilt DI (Android), Riverpod (Flutter) |
| **Background Jobs** | WorkManager (no AlarmManager) |
| **App Locking** | UsageStatsManager + SYSTEM_ALERT_WINDOW |
| **Prayer Times API** | Aladhan API (Retrofit) |
| **Local Storage** | Room Database + DataStore |
| **Location Services** | FusedLocationProviderClient |
| **Notifications** | Firebase Cloud Messaging |
| **Database** | SQLite (via Room) |

### Architecture Flow

```
┌─────────────────────────────────────────────────────────┐
│          Daily Scheduler (WorkManager)                  │
│                (Midnight Sync)                          │
└────────────────────────┬────────────────────────────────┘
                         │
                         ▼
        ┌────────────────────────────────┐
        │   Aladhan API                  │
        │   (Fetch Prayer Times)         │
        │   (GPS-based location)         │
        └────────────┬───────────────────┘
                     │
                     ▼
        ┌────────────────────────────────┐
        │   Room Database Cache          │
        │   (Local Storage)              │
        └────────────┬───────────────────┘
                     │
    ┌────────────────┴─────────────────┐
    │                                  │
    ▼                                  ▼
┌─────────────────┐          ┌────────────────────┐
│ 5 Prayer        │          │ DataStore          │
│ Triggers        │          │ (User Preferences) │
│ (OneTimeWork)   │          └────────────────────┘
└────────┬────────┘
         │
         ▼
┌──────────────────────────────┐
│ AppLock Foreground Service   │
│ (Runs during prayer time)    │
└──────────────┬───────────────┘
               │
    ┌──────────┴──────────┐
    │                     │
    ▼                     ▼
┌─────────────────┐  ┌──────────────────┐
│ UsageStats      │  │ Restricted Apps  │
│ Monitor         │  │ Detector         │
│ (500ms polling) │  │ (Social Media)   │
└────────┬────────┘  └──────────────────┘
         │
         ▼
┌────────────────────────────────────┐
│ SYSTEM_ALERT_WINDOW Overlay        │
│ (Lock Screen UI)                   │
└────────────┬───────────────────────┘
             │
             ▼
    ┌────────────────────┐
    │ Countdown Timer    │
    │ Display            │
    │ (Remaining Time)   │
    └────────┬───────────┘
             │
             ▼
   (Timer reaches 0)
             │
             ▼
    ┌─────────────────────┐
    │ Unlock & Dismiss    │
    │ Overlay             │
    └─────────────────────┘
```

### Core Modules

**Data Layer**
- `AladhanApiService`: REST API integration for prayer times
- `PrayerDao`: Database access for cached prayer schedules
- `LocationRepository`: GPS and cached location management
- `UserPreferencesRepository`: DataStore for user settings

**Domain Layer**
- `PrayerSchedule`: Prayer time model with helper functions
- `LockState`: State machine for app lock lifecycle

**Presentation Layer**
- `MainActivity`: Main activity serving as developer harness
- `AppLockForegroundService`: Core locking engine
- `LockScreenOverlay`: Jetpack Compose UI for lock screen
- `LockViewModel`: State management for lock flow

**Background Layer**
- `DailySchedulerWorker`: Syncs prayer times daily
- `PrayerTriggerWorker`: Triggers at each Azan time
- `BootReceiver`: Re-schedules jobs after device restart

---

## Restricted Apps & Whitelist

### Locked During Prayer
- Social Media: WhatsApp, Instagram, Facebook, TikTok, Twitter, Snapchat
- Gaming: Popular game packages
- Entertainment: YouTube, Netflix, Spotify

### Always Accessible
- Phone Dialer
- SMS/Messaging (system)
- System UI
- Settings
- Emergency apps

---

## Prayer Duration Lock Timer

| Prayer | Duration | Lock Type |
|--------|----------|-----------|
| **Fajr** | 10 min | Soft (can bypass with prayer verification) |
| **Dhuhr** | 15 min | Soft |
| **Asr** | 10 min | Soft |
| **Maghrib** | 7 min | Soft |
| **Isha** | 15 min | Soft |

---

## Permissions & Compliance

### Required Permissions
- `PACKAGE_USAGE_STATS` - Detect foreground app during prayer
- `SYSTEM_ALERT_WINDOW` - Display lock screen overlay
- `ACCESS_FINE_LOCATION` - Precise GPS for prayer time calculation
- `INTERNET` - Fetch prayer times and Firebase messaging
- `FOREGROUND_SERVICE_SPECIAL_USE` - Run foreground service during prayer
- `POST_NOTIFICATIONS` - Send prayer time notifications

### Privacy & Security
- ✅ No AccessibilityService (Android 17+ compliance)
- ✅ On-device ML inference (no cloud camera data)
- ✅ Location data cached locally
- ✅ Excluded from Auto Backup
- ✅ Excluded from Cloud Backup
- ✅ No analytics tracking
- ✅ No personal data collection

### Google Play Compliance
- Sensitive permissions justified in Play Console
- Prominent disclosure of system permissions
- Privacy Policy required (covers location, usage stats)
- Target SDK 34, Min SDK 26

---

## Calculation Methods Supported

Via Aladhan API:
1. **Karachi** (Default) - University of Islamic Sciences, Karachi
2. **ISNA** - Islamic Society of North America
3. **MWL** - Muslim World League
4. **Makkah** - Umm Al-Qura University
5. **Egypt** - Egyptian General Authority of Survey
6. **Custom** - Other supported methods

---

## Firebase Integration

### Features
- **Firebase Authentication**: User login/signup (Google Sign-In)
- **Cloud Firestore**: Store user settings and prayer records
- **Firebase Messaging**: Push notifications for prayer reminders
- **Firebase Analytics**: Track feature usage (privacy-conscious)

### Configuration
- `google-services.json` required in `android/app/` directory
- Firebase project setup via Firebase Console
- Real-time sync of FCM tokens

---

## Offline Capabilities

- Prayer times cached for 7 days locally
- Last known GPS location stored
- User preferences synced offline
- Lock mechanism fully functional without internet
- Notification reminders work via local scheduling

---

## User Experience Flow

### First Launch
1. Splash screen with app branding
2. Permission requests (Location, Usage Stats, Overlay)
3. Onboarding: Select prayer calculation method
4. Enable notifications
5. Grant emergency passcode (optional)
6. Home screen with today's prayer times

### During Prayer Time
1. Notification reminder 5 minutes before Azan
2. App lock activates automatically at prayer time
3. Distracting apps are blocked with overlay
4. Countdown timer displays remaining lock time
5. Lock dismissed after timer completion (prayer duration elapsed)
6. Option to bypass with emergency oath if needed

### Settings
- Change prayer calculation method
- Update location manually
- Customize lock durations per prayer
- Emergency passcode management
- Notification preferences
- Dark mode toggle

---

## Performance Metrics

- **App Size**: 68.2 MB (APK)
- **Startup Time**: <3 seconds
- **Memory Usage**: ~150-200 MB during lock
- **Foreground Service**: ~2-3% CPU usage during prayer
- **Battery Impact**: <5% per day (average user)

---

## Future Enhancements

- [ ] Community challenges (prayer streak leaderboards)
- [ ] Quranic verse of the day
- [ ] Hadith notifications
- [ ] Prayer statistics dashboard
- [ ] Voice-guided prayer timer
- [ ] Social sharing (prayer completion badges)
- [ ] Wearable device support
- [ ] Mosque location finder with navigation
- [ ] Islamic education content library
- [ ] Prayer reminders customization

---

## Development Status

### Completed ✅
- Core app locking engine
- Prayer time fetching and caching
- Automatic timer-based lock system
- Foreground service architecture
- Firebase integration
- Material Design 3 UI
- Dark mode support
- Location services

### In Progress 🔄
- Firebase analytics integration
- Advanced user settings UI
- Notification scheduling refinement
- Backend sync improvements

### TODO 📋
- User onboarding flow improvements
- Settings UI enhancement
- Prayer statistics dashboard
- Community features
- App Store submission

---

## Support & Contact

For issues, feature requests, or contributions:
- GitHub: [SalahGuide Repository](https://github.com/Farhanmanik1/SalahGuide)
- Email: [Contact Developer]

---

## License

This project is open-source and available under the MIT License.

---

**Last Updated**: April 27, 2026  
**App Version**: 1.0.0  
**Min Android**: SDK 26 (Android 8.0)  
**Target Android**: SDK 34 (Android 14)  
**Flutter Version**: 3.11.5+  
**Dart Version**: 3.10.7+
