package com.salatguard.data.local

import androidx.room.Database
import androidx.room.RoomDatabase
import com.salatguard.data.local.entity.PrayerScheduleEntity

/**
 * SalatGuard Room Database.
 *
 * Currently contains a single table: [PrayerScheduleEntity] (prayer_schedules).
 *
 * Version history:
 *   v1 — Initial schema: prayer_schedules table with date-keyed prayer time caching.
 *
 * Note: [fallbackToDestructiveMigration] is enabled in [AppModule] for development convenience.
 * Before production release, proper migration strategies should be added.
 */
@Database(
    entities = [PrayerScheduleEntity::class],
    version = 1,
    exportSchema = true
)
abstract class AppDatabase : RoomDatabase() {
    abstract fun prayerDao(): PrayerDao
}
