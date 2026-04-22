package com.salatguard.data.repository

import androidx.datastore.core.DataStore
import androidx.datastore.core.IOException
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import com.salatguard.util.CalcMethod
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.map
import javax.inject.Inject
import javax.inject.Singleton

/**
 * DataStore-backed repository for user-configurable app settings.
 *
 * Keys and defaults:
 *  - [KEY_CALC_METHOD]         → Int (default: 1 = Karachi)
 *  - [KEY_EMERGENCY_PASSCODE]  → String (default: "786786")
 *  - [KEY_ONBOARDING_DONE]     → Boolean (default: false)
 *  - [KEY_APP_SCHOOL]          → Int (default: 0 = Shafi)
 *
 * All flows catch [IOException] and emit empty preferences as fallback
 * so the app never crashes due to DataStore corruption.
 */
@Singleton
class UserPreferencesRepository @Inject constructor(
    private val dataStore: DataStore<Preferences>
) {
    companion object {
        val KEY_CALC_METHOD = intPreferencesKey("calc_method")
        val KEY_EMERGENCY_PASSCODE = stringPreferencesKey("emergency_passcode")
        val KEY_ONBOARDING_DONE = booleanPreferencesKey("onboarding_done")
        val KEY_ASR_SCHOOL = intPreferencesKey("asr_school")
        val KEY_RESTRICTED_APPS_CUSTOM = stringPreferencesKey("restricted_apps_custom")
        val KEY_CITY_NAME = stringPreferencesKey("city_name")
        val KEY_COUNTRY_NAME = stringPreferencesKey("country_name")
        // Manual mosque times
        val KEY_USE_MANUAL_TIMES = booleanPreferencesKey("use_manual_times")
        val KEY_MANUAL_FAJR    = stringPreferencesKey("manual_fajr")
        val KEY_MANUAL_DHUHR   = stringPreferencesKey("manual_dhuhr")
        val KEY_MANUAL_ASR     = stringPreferencesKey("manual_asr")
        val KEY_MANUAL_MAGHRIB = stringPreferencesKey("manual_maghrib")
        val KEY_MANUAL_ISHA    = stringPreferencesKey("manual_isha")
    }

    // ─── Calculation Method ───────────────────────────────────────────────────

    val calcMethodId: Flow<Int> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_CALC_METHOD] ?: CalcMethod.DEFAULT.id }

    suspend fun setCalcMethod(methodId: Int) =
        dataStore.edit { it[KEY_CALC_METHOD] = methodId }

    // ─── Emergency Bypass Passcode ─────────────────────────────────────────────

    /** Default passcode is "786786" (Islamic significance of 786). */
    val emergencyPasscode: Flow<String> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_EMERGENCY_PASSCODE] ?: "786786" }

    suspend fun setEmergencyPasscode(passcode: String) =
        dataStore.edit { it[KEY_EMERGENCY_PASSCODE] = passcode }

    // ─── Onboarding ───────────────────────────────────────────────────────────

    val isOnboardingDone: Flow<Boolean> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_ONBOARDING_DONE] ?: false }

    suspend fun setOnboardingDone(done: Boolean) =
        dataStore.edit { it[KEY_ONBOARDING_DONE] = done }

    // ─── Asr Juristic School ──────────────────────────────────────────────────

    /** 0 = Shafi (default), 1 = Hanafi */
    val asrSchool: Flow<Int> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_ASR_SCHOOL] ?: 0 }

    suspend fun setAsrSchool(school: Int) =
        dataStore.edit { it[KEY_ASR_SCHOOL] = school }

    // ─── City / Country ───────────────────────────────────────────────────────

    val cityName: Flow<String> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_CITY_NAME] ?: "" }

    val countryName: Flow<String> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_COUNTRY_NAME] ?: "India" }

    suspend fun setCityName(city: String) =
        dataStore.edit { it[KEY_CITY_NAME] = city }

    suspend fun setCountryName(country: String) =
        dataStore.edit { it[KEY_COUNTRY_NAME] = country }

    // ─── Manual Mosque Times ──────────────────────────────────────────────────

    val useManualTimes: Flow<Boolean> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_USE_MANUAL_TIMES] ?: false }

    suspend fun setUseManualTimes(value: Boolean) =
        dataStore.edit { it[KEY_USE_MANUAL_TIMES] = value }

    val manualFajr: Flow<String> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_MANUAL_FAJR] ?: "05:00" }

    val manualDhuhr: Flow<String> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_MANUAL_DHUHR] ?: "13:00" }

    val manualAsr: Flow<String> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_MANUAL_ASR] ?: "16:30" }

    val manualMaghrib: Flow<String> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_MANUAL_MAGHRIB] ?: "19:00" }

    val manualIsha: Flow<String> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[KEY_MANUAL_ISHA] ?: "20:30" }

    suspend fun setManualPrayerTimes(fajr: String, dhuhr: String, asr: String, maghrib: String, isha: String) {
        dataStore.edit { prefs ->
            prefs[KEY_MANUAL_FAJR]    = fajr
            prefs[KEY_MANUAL_DHUHR]   = dhuhr
            prefs[KEY_MANUAL_ASR]     = asr
            prefs[KEY_MANUAL_MAGHRIB] = maghrib
            prefs[KEY_MANUAL_ISHA]    = isha
        }
    }
}
