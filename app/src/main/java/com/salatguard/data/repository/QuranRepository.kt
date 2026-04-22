package com.salatguard.data.repository

import android.util.Log
import com.salatguard.data.remote.QuranApiService
import com.salatguard.data.remote.dto.AyahDto
import com.salatguard.data.remote.dto.SurahMeta
import javax.inject.Inject
import javax.inject.Singleton

/** Domain model for a paired Arabic + translation ayah. */
data class AyahPair(
    val numberInSurah: Int,
    val globalNumber:  Int,
    val arabic:        String,
    val translation:   String,
    val juz:           Int,
    val sajda:         Boolean
)

/** Domain model for a full surah with both editions merged. */
data class QuranSurah(
    val number:                 Int,
    val name:                   String,   // Arabic name
    val englishName:            String,
    val englishNameTranslation: String,
    val revelationType:         String,
    val ayahs:                  List<AyahPair>
)

/**
 * Provides Quran data from alquran.cloud.
 *
 * Surahs are in-memory cached after first fetch so repeated navigation
 * to the same surah is instant without repeated network calls.
 */
@Singleton
class QuranRepository @Inject constructor(
    private val api: QuranApiService
) {
    private companion object {
        const val TAG = "QuranRepository"
    }

    // In-memory caches
    private var surahListCache: List<SurahMeta>? = null
    private val surahDetailCache = mutableMapOf<Int, QuranSurah>()

    /** Returns all 114 surah metadata entries. Cached after first call. */
    suspend fun getAllSurahs(): Result<List<SurahMeta>> {
        surahListCache?.let { return Result.success(it) }
        return try {
            val response = api.getAllSurahs()
            surahListCache = response.data
            Log.d(TAG, "Loaded ${response.data.size} surahs")
            Result.success(response.data)
        } catch (e: Exception) {
            Log.e(TAG, "getAllSurahs failed: ${e.message}")
            Result.failure(e)
        }
    }

    /** Returns a specific surah with Arabic + Ahmed Raza Khan translation merged. */
    suspend fun getSurah(number: Int): Result<QuranSurah> {
        surahDetailCache[number]?.let { return Result.success(it) }
        return try {
            val response = api.getSurah(number)
            val editions = response.data
            if (editions.size < 2) return Result.failure(Exception("Incomplete API response"))

            val arabicEdition      = editions[0]
            val translationEdition = editions[1]

            val arabicMap: Map<Int, AyahDto> =
                arabicEdition.ayahs.associateBy { it.numberInSurah }

            val ayahPairs = translationEdition.ayahs.mapNotNull { tr ->
                val ar = arabicMap[tr.numberInSurah] ?: return@mapNotNull null
                AyahPair(
                    numberInSurah = tr.numberInSurah,
                    globalNumber  = ar.number,
                    arabic        = ar.text,
                    translation   = tr.text,
                    juz           = ar.juz,
                    sajda         = ar.sajda
                )
            }

            val surah = QuranSurah(
                number                 = arabicEdition.number,
                name                   = arabicEdition.name,
                englishName            = arabicEdition.englishName,
                englishNameTranslation = arabicEdition.englishNameTranslation,
                revelationType         = arabicEdition.revelationType,
                ayahs                  = ayahPairs
            )
            surahDetailCache[number] = surah
            Log.d(TAG, "Loaded Surah $number (${surah.englishName}) — ${ayahPairs.size} ayahs")
            Result.success(surah)
        } catch (e: Exception) {
            Log.e(TAG, "getSurah($number) failed: ${e.message}")
            Result.failure(e)
        }
    }
}
