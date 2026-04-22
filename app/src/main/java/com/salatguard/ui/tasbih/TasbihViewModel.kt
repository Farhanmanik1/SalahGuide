package com.salatguard.ui.tasbih

import androidx.lifecycle.ViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

// ─── Standard dhikr sequence ──────────────────────────────────────────────────

data class DhikrPhase(
    val arabic: String,
    val transliteration: String,
    val translation: String,
    val count: Int = 33
)

val DHIKR_SEQUENCE = listOf(
    DhikrPhase("سُبْحَانَ ٱللَّٰهِ", "SubhanAllah", "Glory be to Allah", 33),
    DhikrPhase("ٱلْحَمْدُ لِلَّٰهِ", "Alhamdulillah", "All praise is due to Allah", 33),
    DhikrPhase("ٱللَّٰهُ أَكْبَرُ", "Allahu Akbar", "Allah is the Greatest", 33)
)

// ─── Standard state ───────────────────────────────────────────────────────────

data class TasbihState(
    val phaseIndex: Int = 0,
    val countInPhase: Int = 0,
    val totalCount: Int = 0,
    val roundsCompleted: Int = 0,
    val isComplete: Boolean = false
) {
    val currentPhase: DhikrPhase get() = DHIKR_SEQUENCE[phaseIndex]
    val targetInPhase: Int get() = currentPhase.count
}

// ─── Custom state ──────────────────────────────────────────────────────────────

data class CustomTasbihState(
    val dhikrText: String = "",
    val targetCount: Int = 100,
    val currentCount: Int = 0,
    val isStarted: Boolean = false,
    val isComplete: Boolean = false
)

// ─── ViewModel ────────────────────────────────────────────────────────────────

class TasbihViewModel : ViewModel() {

    // Standard mode
    private val _state = MutableStateFlow(TasbihState())
    val state: StateFlow<TasbihState> = _state.asStateFlow()

    // Custom mode
    private val _customState = MutableStateFlow(CustomTasbihState())
    val customState: StateFlow<CustomTasbihState> = _customState.asStateFlow()

    // ── Standard actions ──────────────────────────────────────────────────────

    fun tap() {
        val s = _state.value
        if (s.isComplete) return

        val newCount = s.countInPhase + 1
        val phaseComplete = newCount >= s.targetInPhase

        _state.value = s.copy(
            countInPhase = newCount,
            totalCount = s.totalCount + 1,
            isComplete = phaseComplete
        )
    }

    fun nextPhase() {
        val s = _state.value
        if (!s.isComplete) return

        val nextIndex = s.phaseIndex + 1
        if (nextIndex >= DHIKR_SEQUENCE.size) {
            _state.value = TasbihState(
                phaseIndex = 0,
                countInPhase = 0,
                totalCount = s.totalCount,
                roundsCompleted = s.roundsCompleted + 1,
                isComplete = false
            )
        } else {
            _state.value = s.copy(
                phaseIndex = nextIndex,
                countInPhase = 0,
                isComplete = false
            )
        }
    }

    fun reset() {
        _state.value = TasbihState()
    }

    // ── Custom actions ────────────────────────────────────────────────────────

    fun updateCustomText(text: String) {
        _customState.value = _customState.value.copy(dhikrText = text)
    }

    fun updateCustomTarget(count: Int) {
        _customState.value = _customState.value.copy(targetCount = count.coerceIn(1, 9999))
    }

    fun startCustomTasbih() {
        _customState.value = _customState.value.copy(
            isStarted = true,
            currentCount = 0,
            isComplete = false
        )
    }

    fun customTap() {
        val s = _customState.value
        if (!s.isStarted || s.isComplete) return

        val newCount = s.currentCount + 1
        _customState.value = s.copy(
            currentCount = newCount,
            isComplete = newCount >= s.targetCount
        )
    }

    fun resetCustom() {
        _customState.value = _customState.value.copy(
            currentCount = 0,
            isStarted = false,
            isComplete = false
        )
    }
}
