# SalatGuard 🕌

An Islamic Digital Wellbeing Android app that locks distracting applications during the 5 daily prayer times (Azan). To unlock, the user must verify their prayer through a live CameraX photo of their prayer mat (sajadah), validated by an on-device TFLite model.

---

## Tech Stack

| Layer | Technology |
|---|---|
| Language | Kotlin |
| UI | Jetpack Compose + Material Design 3 |
| Architecture | MVVM + Hilt (DI) + Coroutines + Flow |
| Background | WorkManager (NO AlarmManager) |
| App Locking | UsageStatsManager + SYSTEM_ALERT_WINDOW (NO AccessibilityService) |
| Camera | CameraX (live capture only — no gallery) |
| ML | TensorFlow Lite (on-device, no network inference) |
| Prayer Times | Aladhan API via Retrofit (lat/lng + Karachi method) |
| Local Storage | Room + DataStore |
| Location | FusedLocationProviderClient |

---

## Google Play Compliance

- ✅ No `AccessibilityService` (violates Play policies / Android 17)
- ✅ `FOREGROUND_SERVICE_SPECIAL_USE` with required `<property>` subtype declaration
- ✅ `PACKAGE_USAGE_STATS` declared with `tools:ignore` + Play Console sensitive permission justification required
- ✅ `SYSTEM_ALERT_WINDOW` justified as focus/wellbeing tool
- ✅ Target SDK 34, Min SDK 26

---

## Build Progress

### ✅ Step 1 — Project Structure & Gradle *(Completed: 2026-04-16)*

Set up the entire Android project scaffold with all dependencies pinned and Play-compliant configuration.

**Files Created:**
| File | Purpose |
|---|---|
| `settings.gradle.kts` | Root project settings, includes `:app` module |
| `build.gradle.kts` | Root Gradle, plugin declarations (AGP 8.5, Kotlin 2.0, Hilt, KSP) |
| `gradle/libs.versions.toml` | Version catalog — single source of truth for all deps |
| `gradle/wrapper/gradle-wrapper.properties` | Gradle 8.7 wrapper config |
| `app/build.gradle.kts` | App-level: all deps (CameraX, TFLite GPU, Retrofit, Hilt, Room, Location), noCompress tflite |
| `app/proguard-rules.pro` | ProGuard rules for Moshi, Retrofit, TFLite, Room, Hilt, WorkManager |
| `app/src/main/AndroidManifest.xml` | All permissions + FOREGROUND_SERVICE_SPECIAL_USE property + service/receiver declarations |
| `app/src/main/java/com/salatguard/SalatGuardApp.kt` | `@HiltAndroidApp` + custom WorkManager init with HiltWorkerFactory |
| `app/src/main/java/com/salatguard/di/AppModule.kt` | Hilt singletons: OkHttpClient, Moshi, Retrofit (Aladhan base URL), Room DB, PrayerDao |
| `app/src/main/res/values/strings.xml` | All user-facing strings + permission rationale messages |
| `app/src/main/res/values/themes.xml` | Minimal theme stub (Compose handles all theming) |
| `app/src/main/res/xml/backup_rules.xml` | Excludes Room DB + DataStore from Android Auto Backup |
| `app/src/main/res/xml/data_extraction_rules.xml` | Cloud backup & device-transfer exclusions |
| `local.properties` | SDK path template |
| `.gitignore` | Standard Android gitignore |

**Key Decisions:**
- `minSdk = 26` (Android 8.0) — reliable `UsageStatsManager` baseline
- `targetSdk = 34` — mandatory for new Play Store submissions
- TFLite GPU delegate included with graceful CPU fallback
- `noCompress += "tflite"` — required for `MappedByteBuffer` loading
- Hilt WorkManager custom initializer removes default `InitializationProvider`

---

### ✅ Step 2 — Data Layer + WorkManager Scheduling *(Completed: 2026-04-16)*

Full data pipeline: Aladhan API integration, Room caching, GPS location, DataStore preferences, and WorkManager prayer trigger scheduling.

**Files Created:**
| File | Purpose |
|---|---|
| `domain/model/PrayerName.kt` | Enum: FAJR, DHUHR, ASR, MAGHRIB, ISHA with display name + prayer duration |
| `domain/model/Prayer.kt` | Domain model: prayer name + LocalTime |
| `domain/model/PrayerSchedule.kt` | Domain model: today's 5 prayers + helpers (currentPrayer, nextPrayer) |
| `domain/model/LockState.kt` | Sealed class state machine: Idle, Locked, TimerRunning, Unlocked |
| `util/TimeUtils.kt` | Parses Aladhan time strings (strips timezone suffix like "(PKT)") |
| `util/CalcMethod.kt` | Enum of Aladhan calculation methods (Karachi=1 default) |
| `data/remote/AladhanApiService.kt` | Retrofit interface: `GET v1/timings/{timestamp}?latitude&longitude&method` |
| `data/remote/dto/PrayerTimesResponse.kt` | Moshi DTOs: full Aladhan API response tree |
| `data/local/entity/PrayerScheduleEntity.kt` | Room entity: stores daily prayer times keyed by date string |
| `data/local/PrayerDao.kt` | Room DAO: insert, getByDate, deleteOlderThan |
| `data/local/AppDatabase.kt` | Room `@Database` referencing PrayerScheduleEntity |
| `data/repository/PrayerTimesRepository.kt` | Cache-first: Room → Aladhan API fallback; maps DTOs to domain models |
| `data/repository/LocationRepository.kt` | FusedLocationClient with DataStore fallback for last known lat/lng |
| `data/repository/UserPreferencesRepository.kt` | DataStore: calc method (Karachi default), emergency passcode, onboarding flag |
| `work/WorkScheduler.kt` | Schedules PeriodicWork (daily midnight sync) + 5 OneTimeWork prayer triggers |
| `work/DailySchedulerWorker.kt` | `@HiltWorker`: fetches today's times, schedules prayer triggers, prunes old DB rows |
| `work/PrayerTriggerWorker.kt` | `@HiltWorker`: fires at Azan time, starts `AppLockForegroundService` |
| `receiver/BootReceiver.kt` | `@AndroidEntryPoint`: re-schedules WorkManager after device reboot |
| `di/DataStoreModule.kt` | Hilt module providing `DataStore<Preferences>` singleton |
| Updated `di/AppModule.kt` | Added `AladhanApiService` provider |

**Key Decisions:**
- Aladhan API called with `lat/lng + method=1 (Karachi)` — no city string needed
- `enqueueUniquePeriodicWork(KEEP)` prevents duplicate daily sync workers
- `enqueueUniqueWork(REPLACE)` for each prayer trigger — safe to re-call on boot
- WorkManager `setConstraints(CONNECTED)` on daily sync (retries automatically)
- DataStore stores last known lat/lng so offline re-boots can still use cached location

---

### ✅ Step 3 — App-Blocking Engine *(Completed: 2026-04-16)*

Foreground Service + UsageStatsManager + SYSTEM_ALERT_WINDOW overlay. This handles the actual locking of apps without using restricted AccessibilityServices.

**Files Created:**
| File | Purpose |
|---|---|
| `config/RestrictedAppsConfig.kt` | Static lists of `RESTRICTED_PACKAGES` (social media) and `WHITELISTED_PACKAGES` (dialer, SMS, system UI). |
| `service/ForegroundPackagePoller.kt` | Uses `UsageEvents` (via `UsageStatsManager`) to accurately detect the foreground app every 500ms. |
| `service/AppLockForegroundService.kt` | The heart of the block engine. Runs as a `FOREGROUND_SERVICE` under the `specialUse` subtype. Start at Azan time, runs the `ForegroundPackagePoller`, and triggers the overlay if a restricted app is opened. |
| `ui/SystemAlertWindowManager.kt` | Injects a Jetpack Compose View directly into the `WindowManager` using `TYPE_APPLICATION_OVERLAY`. Handles custom Lifecycle/SavedState hooks to make Compose work outside an Activity. |

---

### ✅ Step 4 — Lock Screen UI *(Completed: 2026-04-16)*

Compose UI drawn directly over distracting apps, handling camera live-feed inference and countdown states.

**Files Created:**
| File | Purpose |
|---|---|
| `ui/LockViewModel.kt` | Manages the `LockState` state machine (Locked → Verification → Timer → Unlocked). |
| `ui/LockScreenOverlay.kt` | High-fidelity Compose layout. Embeds CameraX `AndroidView`, shows inference feedback, displays massive countdown timer, and includes the Emergency Bypass passcode dialog. |
| `ui/camera/CameraXManager.kt` | Manages `ProcessCameraProvider`. Uses `ImageAnalysis` (not `ImageCapture`) to pull frames continuously in memory without ever saving to disk/gallery. |
| `ml/PrayerMatClassifier.kt` | **STUB:** Simulates the TFLite inference. Yields random >85% confidence to test UI transitions. Real implementation will load `prayer_mat_detector.tflite` here later. |
| `ui/MainActivity.kt` | The only actual Activity in the app. Acts as a developer harness to verify permissions (`PACKAGE_USAGE_STATS` and `SYSTEM_ALERT_WINDOW`) and trigger WorkManager syncs manually for testing. |

---

## Architecture Diagram

```
[WorkManager DailySchedulerWorker]
        │ (every midnight)
        ▼
[Aladhan API] ──► [Room Cache]
        │
        ▼
[PrayerTriggerWorker × 5]
        │ (at each Azan time)
        ▼
[AppLockForegroundService]
        │ polls every 500ms
        ▼
[UsageStatsManager] ──► restricted app detected?
        │
        ▼
[SYSTEM_ALERT_WINDOW LockScreenOverlay]
        │
        ├── [CameraX Preview]
        │         │
        │         ▼
        │   [TFLite Classifier] ──► confidence > 85%?
        │                                   │
        │                                   ▼
        └──────────────────────► [Countdown Timer]
                                             │ reaches 0
                                             ▼
                                    [Overlay Dismissed]
```

---

## Prayer Durations (Lock Timer)

| Prayer | Duration |
|---|---|
| Fajr | 10 minutes |
| Dhuhr | 15 minutes |
| Asr | 10 minutes |
| Maghrib | 7 minutes |
| Isha | 15 minutes |

---

## Default Calculation Method

**Karachi** — University of Islamic Sciences, Karachi (method ID: 1 on Aladhan API)
Fajr angle: 18°, Isha angle: 18°

User can change via Settings screen (Step 4).

---

## Play Store Declarations Required (before publishing)

1. **Sensitive Permissions** → `PACKAGE_USAGE_STATS`: Justify as "detect foreground app during prayer time to show focus overlay"
2. **Prominent Disclosure** → `SYSTEM_ALERT_WINDOW`: Justify as "draw prayer focus overlay over distracting apps"
3. **Privacy Policy** required (covers location + usage stats)
4. **`FOREGROUND_SERVICE_SPECIAL_USE`** subtype already declared in `AndroidManifest.xml`
