package com.salatguard.ui.onboarding

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.salatguard.data.repository.UserPreferencesRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import javax.inject.Inject

@HiltViewModel
class OnboardingViewModel @Inject constructor(
    private val userPrefsRepository: UserPreferencesRepository
) : ViewModel() {

    private val _calcMethod = MutableStateFlow(1) // 1 = Karachi
    val calcMethod: StateFlow<Int> = _calcMethod.asStateFlow()

    private val _asrSchool = MutableStateFlow(0) // 0 = Shafi
    val asrSchool: StateFlow<Int> = _asrSchool.asStateFlow()

    private val _passcode = MutableStateFlow("786786")
    val passcode: StateFlow<String> = _passcode.asStateFlow()

    fun updateCalcMethod(methodId: Int) {
        _calcMethod.value = methodId
    }

    fun updateAsrSchool(schoolId: Int) {
        _asrSchool.value = schoolId
    }

    fun updatePasscode(newPasscode: String) {
        // Enforce max length of 8, only numbers optionally, but let UI handle some.
        _passcode.value = newPasscode
    }

    fun finishOnboarding() {
        viewModelScope.launch {
            userPrefsRepository.setCalcMethod(_calcMethod.value)
            userPrefsRepository.setAsrSchool(_asrSchool.value)
            userPrefsRepository.setEmergencyPasscode(_passcode.value)
            userPrefsRepository.setOnboardingDone(true)
        }
    }
}
