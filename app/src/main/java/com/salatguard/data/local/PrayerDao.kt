package com.salatguard.data.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import com.salatguard.data.local.entity.PrayerScheduleEntity

/**
 * Data Access Object for the [PrayerScheduleEntity] table.
 *
 * All operations are `suspend` for safe coroutine integration.
 */
@Dao
interface PrayerDao {

    /**
     * Retrieves the prayer schedule for a specific date.
     *
     * @param dateStr  Date in "dd-MM-yyyy" format.
     * @return The cached entity, or null if no schedule has been fetched for this date.
     */
    @Query("SELECT * FROM prayer_schedules WHERE dateStr = :dateStr LIMIT 1")
    suspend fun getByDate(dateStr: String): PrayerScheduleEntity?

    /**
     * Inserts or replaces a prayer schedule.
     * REPLACE strategy handles re-fetching on location change or method update.
     */
    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insert(entity: PrayerScheduleEntity)

    /**
     * Deletes all cached schedules older than [dateStr].
     * Called by [DailySchedulerWorker] to prevent unbounded DB growth.
     *
     * @param dateStr  Keep only records on or after this date ("dd-MM-yyyy").
     */
    @Query("DELETE FROM prayer_schedules WHERE dateStr < :dateStr")
    suspend fun deleteOlderThan(dateStr: String)

    /**
     * Returns all cached schedules (useful for debugging/testing).
     */
    @Query("SELECT * FROM prayer_schedules ORDER BY dateStr DESC")
    suspend fun getAll(): List<PrayerScheduleEntity>
}
