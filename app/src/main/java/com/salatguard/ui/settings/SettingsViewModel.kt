package com.salatguard.ui.settings

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.salatguard.data.repository.UserPreferencesRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import javax.inject.Inject

@HiltViewModel
class SettingsViewModel @Inject constructor(
    private val userPrefsRepository: UserPreferencesRepository
) : ViewModel() {

    val calcMethod = userPrefsRepository.calcMethodId.stateIn(
        scope = viewModelScope,
        started = SharingStarted.WhileSubscribed(5000),
        initialValue = 1
    )

    val asrSchool = userPrefsRepository.asrSchool.stateIn(
        scope = viewModelScope,
        started = SharingStarted.WhileSubscribed(5000),
        initialValue = 0
    )

    val passcode = userPrefsRepository.emergencyPasscode.stateIn(
        scope = viewModelScope,
        started = SharingStarted.WhileSubscribed(5000),
        initialValue = "786786"
    )

    fun updateCalcMethod(methodId: Int) {
        viewModelScope.launch {
            userPrefsRepository.setCalcMethod(methodId)
        }
    }

    fun updateAsrSchool(schoolId: Int) {
        viewModelScope.launch {
            userPrefsRepository.setAsrSchool(schoolId)
        }
    }

    fun updatePasscode(newPasscode: String) {
        viewModelScope.launch {
            userPrefsRepository.setEmergencyPasscode(newPasscode)
        }
    }
}
