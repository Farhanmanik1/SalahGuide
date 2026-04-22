package com.salatguard.data.remote

import com.salatguard.data.remote.dto.SurahEditionsResponse
import com.salatguard.data.remote.dto.SurahListResponse
import retrofit2.http.GET
import retrofit2.http.Path

/**
 * Retrofit interface for AlQuran Cloud API.
 * Base URL: https://api.alquran.cloud/
 * Docs: https://alquran.cloud/api
 *
 * Translation used: en.ahmedraza — Ahmed Raza Khan (Kanzul Iman), Ahle Sunnat Wa Jamaat.
 */
interface QuranApiService {

    /** Returns the list of all 114 surahs with metadata (no ayahs). */
    @GET("v1/surah")
    suspend fun getAllSurahs(): SurahListResponse

    /**
     * Returns the full surah with two editions:
     *  [0] quran-uthmani  — Arabic (Uthmani script)
     *  [1] en.ahmedraza   — English (Ahmed Raza Khan, Kanzul Iman — Ahle Sunnat)
     */
    @GET("v1/surah/{number}/editions/quran-uthmani,en.ahmedraza")
    suspend fun getSurah(@Path("number") number: Int): SurahEditionsResponse
}
