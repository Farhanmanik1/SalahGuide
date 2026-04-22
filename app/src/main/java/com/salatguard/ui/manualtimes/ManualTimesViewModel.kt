package com.salatguard.ui.manualtimes

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.salatguard.data.repository.UserPreferencesRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import javax.inject.Inject

data class ManualTimesState(
    val fajr: String    = "05:00",
    val dhuhr: String   = "13:00",
    val asr: String     = "16:30",
    val maghrib: String = "19:00",
    val isha: String    = "20:30",
    val useManual: Boolean = false,
    val saved: Boolean  = false
)

@HiltViewModel
class ManualTimesViewModel @Inject constructor(
    private val userPrefsRepository: UserPreferencesRepository
) : ViewModel() {

    private val _state = MutableStateFlow(ManualTimesState())
    val state: StateFlow<ManualTimesState> = _state.asStateFlow()

    init {
        viewModelScope.launch {
            _state.value = ManualTimesState(
                fajr      = userPrefsRepository.manualFajr.first(),
                dhuhr     = userPrefsRepository.manualDhuhr.first(),
                asr       = userPrefsRepository.manualAsr.first(),
                maghrib   = userPrefsRepository.manualMaghrib.first(),
                isha      = userPrefsRepository.manualIsha.first(),
                useManual = userPrefsRepository.useManualTimes.first()
            )
        }
    }

    fun onFajrChanged(v: String)    { _state.value = _state.value.copy(fajr = v, saved = false) }
    fun onDhuhrChanged(v: String)   { _state.value = _state.value.copy(dhuhr = v, saved = false) }
    fun onAsrChanged(v: String)     { _state.value = _state.value.copy(asr = v, saved = false) }
    fun onMaghribChanged(v: String) { _state.value = _state.value.copy(maghrib = v, saved = false) }
    fun onIshaChanged(v: String)    { _state.value = _state.value.copy(isha = v, saved = false) }

    fun toggleUseManual(value: Boolean) {
        _state.value = _state.value.copy(useManual = value)
        viewModelScope.launch {
            userPrefsRepository.setUseManualTimes(value)
        }
    }

    fun save() {
        viewModelScope.launch {
            val s = _state.value
            userPrefsRepository.setManualPrayerTimes(s.fajr, s.dhuhr, s.asr, s.maghrib, s.isha)
            if (s.useManual) userPrefsRepository.setUseManualTimes(true)
            _state.value = s.copy(saved = true)
        }
    }
}
