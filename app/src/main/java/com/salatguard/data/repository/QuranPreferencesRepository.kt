package com.salatguard.data.repository

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.core.stringSetPreferencesKey
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Persists all Quran-related user state in DataStore:
 *  - Last-read surah + ayah (for "Continue Reading" card)
 *  - Font size preference (1=Small, 2=Medium, 3=Large)
 *  - Bookmarked ayahs stored as Set<"surahNum:ayahNum">
 */
@Singleton
class QuranPreferencesRepository @Inject constructor(
    private val dataStore: DataStore<Preferences>
) {
    private companion object {
        val KEY_LAST_SURAH   = intPreferencesKey("quran_last_surah")
        val KEY_LAST_AYAH    = intPreferencesKey("quran_last_ayah")
        val KEY_FONT_SIZE    = intPreferencesKey("quran_font_size")
        val KEY_BOOKMARKS    = stringSetPreferencesKey("quran_bookmarks")
        val KEY_LAST_NAME    = stringPreferencesKey("quran_last_surah_name")
    }

    // ── Last Read ────────────────────────────────────────────────────────────

    val lastSurahNumber: Flow<Int>    = dataStore.data.map { it[KEY_LAST_SURAH] ?: 0 }
    val lastAyahNumber:  Flow<Int>    = dataStore.data.map { it[KEY_LAST_AYAH]  ?: 0 }
    val lastSurahName:   Flow<String> = dataStore.data.map { it[KEY_LAST_NAME]  ?: "" }

    suspend fun saveLastRead(surahNumber: Int, ayahNumber: Int, surahName: String) {
        dataStore.edit { prefs ->
            prefs[KEY_LAST_SURAH] = surahNumber
            prefs[KEY_LAST_AYAH]  = ayahNumber
            prefs[KEY_LAST_NAME]  = surahName
        }
    }

    // ── Font Size ────────────────────────────────────────────────────────────

    /** 1 = Small (18sp), 2 = Medium (22sp, default), 3 = Large (28sp) */
    val fontSize: Flow<Int> = dataStore.data.map { it[KEY_FONT_SIZE] ?: 2 }

    suspend fun saveFontSize(size: Int) {
        dataStore.edit { prefs -> prefs[KEY_FONT_SIZE] = size.coerceIn(1, 3) }
    }

    // ── Bookmarks ────────────────────────────────────────────────────────────

    /** Set of strings formatted as "surahNumber:ayahNumber", e.g. "2:255". */
    val bookmarks: Flow<Set<String>> = dataStore.data.map { it[KEY_BOOKMARKS] ?: emptySet() }

    suspend fun toggleBookmark(surahNumber: Int, ayahNumber: Int) {
        val key = "$surahNumber:$ayahNumber"
        dataStore.edit { prefs ->
            val current = prefs[KEY_BOOKMARKS]?.toMutableSet() ?: mutableSetOf()
            if (key in current) current.remove(key) else current.add(key)
            prefs[KEY_BOOKMARKS] = current
        }
    }

    suspend fun isBookmarked(surahNumber: Int, ayahNumber: Int): Boolean {
        val key = "$surahNumber:$ayahNumber"
        var result = false
        dataStore.data.map { it[KEY_BOOKMARKS] ?: emptySet() }
            .collect { result = key in it }
        return result
    }
}
