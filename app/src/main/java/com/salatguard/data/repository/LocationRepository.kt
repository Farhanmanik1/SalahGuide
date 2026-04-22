package com.salatguard.data.repository

import android.Manifest
import android.content.Context
import android.location.Location
import android.util.Log
import androidx.annotation.RequiresPermission
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.doublePreferencesKey
import androidx.datastore.preferences.core.edit
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import com.google.android.gms.tasks.CancellationTokenSource
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.tasks.await
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Provides the device's current geographic coordinates.
 *
 * Strategy (in order of preference):
 *  1. FusedLocationProviderClient.getCurrentLocation() — fresh GPS/network fix
 *  2. FusedLocationProviderClient.lastLocation         — cached OS location
 *  3. DataStore last-known coordinates                 — survives reboots / offline
 *
 * Coordinates are persisted to DataStore after every successful fetch so
 * Workers running after a reboot (before the user opens the app) can still
 * schedule prayer times using the last known position.
 */
@Singleton
class LocationRepository @Inject constructor(
    @ApplicationContext private val context: Context,
    private val dataStore: DataStore<Preferences>
) {
    private companion object {
        const val TAG = "LocationRepository"
        val KEY_LAT = doublePreferencesKey("last_known_lat")
        val KEY_LNG = doublePreferencesKey("last_known_lng")

        // Fallback to Mecca if truly nothing is available (should never happen in practice)
        const val FALLBACK_LAT = 21.3891
        const val FALLBACK_LNG = 39.8579
    }

    private val fusedClient = LocationServices.getFusedLocationProviderClient(context)

    /**
     * Returns the best available [Location].
     *
     * Callers MUST hold either [ACCESS_FINE_LOCATION] or [ACCESS_COARSE_LOCATION].
     * In Workers, this permission is already granted by the user during onboarding.
     */
    @RequiresPermission(anyOf = [
        Manifest.permission.ACCESS_FINE_LOCATION,
        Manifest.permission.ACCESS_COARSE_LOCATION
    ])
    suspend fun getCurrentLocation(): Location? {
        // 1. Try a fresh location fix (BALANCED_POWER_ACCURACY is sufficient for city-level prayer times)
        val cancellationToken = CancellationTokenSource()
        return try {
            val fresh = fusedClient.getCurrentLocation(
                Priority.PRIORITY_BALANCED_POWER_ACCURACY,
                cancellationToken.token
            ).await()
            if (fresh != null) {
                persistLocation(fresh.latitude, fresh.longitude)
                Log.d(TAG, "Fresh location: ${fresh.latitude}, ${fresh.longitude}")
                fresh
            } else {
                getFallbackLocation()
            }
        } catch (e: Exception) {
            Log.w(TAG, "getCurrentLocation failed: ${e.message}")
            getFallbackLocation()
        } finally {
            cancellationToken.cancel()
        }
    }

    /**
     * Returns cached location from DataStore as [Pair<lat, lng>].
     * Used when permission is not available or location fetch fails.
     */
    suspend fun getLastKnownCoordinates(): Pair<Double, Double> {
        val prefs = dataStore.data.first()
        val lat = prefs[KEY_LAT] ?: FALLBACK_LAT
        val lng = prefs[KEY_LNG] ?: FALLBACK_LNG
        return Pair(lat, lng)
    }

    private suspend fun getFallbackLocation(): Location? {
        // 2. Try OS last-known location
        return try {
            val last = fusedClient.lastLocation.await()
            if (last != null) {
                persistLocation(last.latitude, last.longitude)
                Log.d(TAG, "Using OS last location: ${last.latitude}, ${last.longitude}")
                last
            } else {
                // 3. Use DataStore persisted fallback — never block the Worker
                val (lat, lng) = getLastKnownCoordinates()
                Log.w(TAG, "Using DataStore persisted location: $lat, $lng")
                Location("datastore").apply {
                    latitude = lat
                    longitude = lng
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "All location strategies failed: ${e.message}")
            null
        }
    }

    private suspend fun persistLocation(lat: Double, lng: Double) {
        dataStore.edit { prefs ->
            prefs[KEY_LAT] = lat
            prefs[KEY_LNG] = lng
        }
    }
}
