package com.salatguard.ui.settings

import android.app.AppOpsManager
import android.content.Context
import android.os.Process
import android.provider.Settings
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.salatguard.data.repository.UserPreferencesRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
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

    // ── System permission states ──────────────────────────────────────────────

    private val _hasUsageStats = MutableStateFlow(false)
    val hasUsageStats: StateFlow<Boolean> = _hasUsageStats.asStateFlow()

    private val _hasOverlay = MutableStateFlow(false)
    val hasOverlay: StateFlow<Boolean> = _hasOverlay.asStateFlow()

    /** Call from the composable on each ON_RESUME to get fresh state. */
    fun checkPermissions(context: Context) {
        _hasOverlay.value = Settings.canDrawOverlays(context)
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = appOps.checkOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            Process.myUid(),
            context.packageName
        )
        _hasUsageStats.value = mode == AppOpsManager.MODE_ALLOWED
    }

    // ── Prefs updates ─────────────────────────────────────────────────────────

    fun updateCalcMethod(methodId: Int) {
        viewModelScope.launch { userPrefsRepository.setCalcMethod(methodId) }
    }

    fun updateAsrSchool(schoolId: Int) {
        viewModelScope.launch { userPrefsRepository.setAsrSchool(schoolId) }
    }

    fun updatePasscode(newPasscode: String) {
        viewModelScope.launch { userPrefsRepository.setEmergencyPasscode(newPasscode) }
    }
}
