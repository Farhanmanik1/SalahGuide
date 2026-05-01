package com.salatguard.domain.model

/**
 * State machine for the app-locking lifecycle.
 *
 * Transitions:
 *   Idle ──(Azan fires)──► Locked
 *   Locked ──(timer starts)──► TimerRunning
 *   TimerRunning ──(countdown = 0)──► Idle
 *   Locked ──(emergency bypass)──► Idle
 */
sealed class LockState {

    /** No active prayer lock. Device operates normally. */
    data object Idle : LockState()

    /**
     * A prayer lock is active. The overlay is visible.
     * The countdown timer will start immediately.
     *
     * @param prayer The prayer that triggered the lock.
     */
    data class Locked(
        val prayer: PrayerName
    ) : LockState()

    /**
     * Mat was verified. The countdown timer is now running.
     * The overlay remains visible until [remainingSeconds] reaches 0.
     *
     * @param prayer           The prayer associated with this timer.
     * @param remainingSeconds Seconds left on the prayer countdown.
     */
    data class TimerRunning(
        val prayer: PrayerName,
        val remainingSeconds: Long
    ) : LockState()

    /**
     * Timer reached 0. Overlay is being dismissed.
     * This state is transient — UI should transition back to Idle.
     */
    data object Unlocked : LockState()
}
