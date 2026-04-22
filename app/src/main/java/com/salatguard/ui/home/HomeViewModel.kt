package com.salatguard.ui.home

import android.Manifest
import android.app.AppOpsManager
import android.content.Context
import android.os.Build
import android.os.Process
import android.provider.Settings
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.salatguard.data.repository.PrayerTimesRepository
import com.salatguard.data.repository.UserPreferencesRepository
import com.salatguard.domain.model.Prayer
import com.salatguard.domain.model.PrayerName
import com.salatguard.domain.model.PrayerSchedule
import com.salatguard.util.TimeUtils
import dagger.hilt.android.lifecycle.HiltViewModel
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import java.time.LocalDate
import javax.inject.Inject

sealed class HomeUiState {
    object Loading : HomeUiState()
    data class Success(val schedule: PrayerSchedule) : HomeUiState()
    data class Error(val message: String) : HomeUiState()
    object PermissionRequired : HomeUiState()
}

@HiltViewModel
class HomeViewModel @Inject constructor(
    @ApplicationContext private val appContext: Context,
    private val prayerTimesRepository: PrayerTimesRepository,
    private val userPreferencesRepository: UserPreferencesRepository,
    private val prayerAlarmScheduler: com.salatguard.work.PrayerAlarmScheduler
) : ViewModel() {

    private val _hasUsageStats = MutableStateFlow(false)
    val hasUsageStats: StateFlow<Boolean> = _hasUsageStats.asStateFlow()

    private val _hasOverlay = MutableStateFlow(false)
    val hasOverlay: StateFlow<Boolean> = _hasOverlay.asStateFlow()

    private val _prayerUiState = MutableStateFlow<HomeUiState>(HomeUiState.Loading)
    val prayerUiState: StateFlow<HomeUiState> = _prayerUiState.asStateFlow()

    // City search state (shown in the search bar)
    private val _cityInput = MutableStateFlow("")
    val cityInput: StateFlow<String> = _cityInput.asStateFlow()

    // Persisted city name (what was last successfully searched)
    val savedCity = userPreferencesRepository.cityName.stateIn(
        scope = viewModelScope,
        started = SharingStarted.WhileSubscribed(5000),
        initialValue = ""
    )

    fun onCityInputChanged(value: String) {
        _cityInput.value = value
    }

    fun checkPermissions(context: Context) {
        _hasOverlay.value = Settings.canDrawOverlays(context)
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        }
        _hasUsageStats.value = mode == AppOpsManager.MODE_ALLOWED
    }

    /** Fetch by city name — does NOT require Location runtime permission */
    fun fetchByCity(city: String, country: String = "India") {
        val trimmedCity = city.trim()
        if (trimmedCity.isEmpty()) return
        viewModelScope.launch {
            _prayerUiState.value = HomeUiState.Loading
            val result = prayerTimesRepository.getTodayScheduleByCity(trimmedCity, country)
            if (result.isSuccess) {
                userPreferencesRepository.setCityName(trimmedCity)
                userPreferencesRepository.setCountryName(country)
                val schedule = result.getOrThrow()
                // Schedule exact AlarmManager triggers for each remaining prayer today
                prayerAlarmScheduler.schedulePrayerAlarms(schedule)
                _prayerUiState.value = HomeUiState.Success(schedule)
            } else {
                _prayerUiState.value = HomeUiState.Error(
                    "City not found: \"$trimmedCity\". Try a larger city or check spelling."
                )
            }
        }
    }

    /** On first load, check flag and load manual or city-saved times */
    fun loadSavedCity() {
        viewModelScope.launch {
            val useManual = userPreferencesRepository.useManualTimes.first()
            if (useManual) {
                loadManualTimes()
                return@launch
            }
            val city = userPreferencesRepository.cityName
                .stateIn(viewModelScope, SharingStarted.Eagerly, "").value
            val country = userPreferencesRepository.countryName
                .stateIn(viewModelScope, SharingStarted.Eagerly, "India").value
            if (city.isNotEmpty()) {
                _cityInput.value = city
                fetchByCity(city, country)
            } else {
                _prayerUiState.value = HomeUiState.Error("Enter your city above to see prayer times.")
            }
        }
    }

    /** Build a PrayerSchedule from saved manual times (no network needed) */
    fun loadManualTimes() {
        viewModelScope.launch {
            try {
                val prayers = listOf(
                    Prayer(PrayerName.FAJR,    TimeUtils.parseAladhanTime(userPreferencesRepository.manualFajr.first())),
                    Prayer(PrayerName.DHUHR,   TimeUtils.parseAladhanTime(userPreferencesRepository.manualDhuhr.first())),
                    Prayer(PrayerName.ASR,     TimeUtils.parseAladhanTime(userPreferencesRepository.manualAsr.first())),
                    Prayer(PrayerName.MAGHRIB, TimeUtils.parseAladhanTime(userPreferencesRepository.manualMaghrib.first())),
                    Prayer(PrayerName.ISHA,    TimeUtils.parseAladhanTime(userPreferencesRepository.manualIsha.first()))
                )
                val schedule = PrayerSchedule(
                    date = LocalDate.now(),
                    prayers = prayers,
                    timezone = "Asia/Kolkata",
                    latitude = 0.0,
                    longitude = 0.0
                )
                // Schedule exact alarms even for manual times
                prayerAlarmScheduler.schedulePrayerAlarms(schedule)
                _prayerUiState.value = HomeUiState.Success(schedule)
            } catch (e: Exception) {
                _prayerUiState.value = HomeUiState.Error("Could not load mosque times: ${e.message}")
            }
        }
    }

    @Suppress("UNUSED")
    @androidx.annotation.RequiresPermission(anyOf = [Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION])
    fun fetchPrayerTimes(forceRefresh: Boolean = false) {
        viewModelScope.launch {
            _prayerUiState.value = HomeUiState.Loading
            val result = prayerTimesRepository.getTodaySchedule(forceRefresh)
            _prayerUiState.value = if (result.isSuccess) {
                HomeUiState.Success(result.getOrThrow())
            } else {
                HomeUiState.Error(result.exceptionOrNull()?.message ?: "Failed to load prayer times")
            }
        }
    }
}
