package com.salatguard.ui

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.salatguard.domain.model.LockState
import com.salatguard.domain.model.PrayerName
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

/**
 * Manages the state of the SYSTEM_ALERT_WINDOW overlay.
 *
 * The verification step (camera / prayer mat) has been removed.
 * When a prayer lock fires, the timer starts immediately using the
 * per-prayer durations defined in [PrayerName.durationSeconds].
 *
 * NOTE: Not annotated with @HiltViewModel — created outside an Activity
 * via [SystemAlertWindowManager] using a custom [ViewModelStoreOwner].
 */
class LockViewModel : ViewModel() {

    private val _uiState = MutableStateFlow<LockState>(LockState.Idle)
    val uiState: StateFlow<LockState> = _uiState.asStateFlow()

    private var timerJob: Job? = null

    /**
     * Called when a prayer alarm fires.
     * Immediately starts the countdown — no camera verification required.
     */
    fun startLock(prayer: PrayerName) {
        // Guard: don't restart if a timer is already counting down
        if (_uiState.value is LockState.TimerRunning) return
        startTimer(prayer)
    }

    private fun startTimer(prayer: PrayerName) {
        timerJob?.cancel()
        timerJob = viewModelScope.launch {
            var remaining = prayer.durationSeconds
            _uiState.value = LockState.TimerRunning(prayer, remaining)

            while (remaining > 0) {
                delay(1000L)
                remaining--
                if (_uiState.value is LockState.TimerRunning) {
                    _uiState.update { LockState.TimerRunning(prayer, remaining) }
                } else {
                    break // Interrupted by emergency bypass
                }
            }

            if (remaining <= 0L) {
                _uiState.value = LockState.Unlocked
            }
        }
    }

    /**
     * Called when the user confirms the oath and wants to bypass the lock.
     * The moral accountability is enforced by the oath text in the UI.
     */
    fun bypass() {
        timerJob?.cancel()
        _uiState.value = LockState.Unlocked
    }

    override fun onCleared() {
        super.onCleared()
        timerJob?.cancel()
    }
}

/**
 * Factory for creating [LockViewModel] outside of an Activity.
 */
class LockViewModelFactory : ViewModelProvider.Factory {
    @Suppress("UNCHECKED_CAST")
    override fun <T : ViewModel> create(modelClass: Class<T>): T {
        return LockViewModel() as T
    }
}
