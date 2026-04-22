package com.salatguard.data.remote.dto

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

// ── Surah List (GET /v1/surah) ────────────────────────────────────────────────

@JsonClass(generateAdapter = true)
data class SurahListResponse(
    @Json(name = "code")   val code:   Int,
    @Json(name = "status") val status: String,
    @Json(name = "data")   val data:   List<SurahMeta>
)

/** Lightweight surah info — returned by the list endpoint (no ayahs). */
@JsonClass(generateAdapter = true)
data class SurahMeta(
    @Json(name = "number")                  val number:                 Int,
    @Json(name = "name")                    val name:                   String,   // Arabic
    @Json(name = "englishName")             val englishName:            String,
    @Json(name = "englishNameTranslation")  val englishNameTranslation: String,
    @Json(name = "numberOfAyahs")           val numberOfAyahs:          Int,
    @Json(name = "revelationType")          val revelationType:          String    // Meccan | Medinan
)

// ── Full Surah with Editions (GET /v1/surah/{n}/editions/...) ─────────────────

@JsonClass(generateAdapter = true)
data class SurahEditionsResponse(
    @Json(name = "code")   val code:   Int,
    @Json(name = "status") val status: String,
    @Json(name = "data")   val data:   List<SurahEdition>   // [0]=Arabic, [1]=Translation
)

/** One edition of a surah (Arabic OR translation). */
@JsonClass(generateAdapter = true)
data class SurahEdition(
    @Json(name = "number")                  val number:                 Int,
    @Json(name = "name")                    val name:                   String,
    @Json(name = "englishName")             val englishName:            String,
    @Json(name = "englishNameTranslation")  val englishNameTranslation: String,
    @Json(name = "revelationType")          val revelationType:          String,
    @Json(name = "numberOfAyahs")           val numberOfAyahs:          Int,
    @Json(name = "ayahs")                   val ayahs:                  List<AyahDto>,
    @Json(name = "edition")                 val edition:                 EditionInfo
)

@JsonClass(generateAdapter = true)
data class AyahDto(
    @Json(name = "number")        val number:        Int,     // global Quran number
    @Json(name = "text")          val text:          String,
    @Json(name = "numberInSurah") val numberInSurah: Int,
    @Json(name = "juz")           val juz:           Int,
    @Json(name = "sajda")         val sajda:         Boolean
)

@JsonClass(generateAdapter = true)
data class EditionInfo(
    @Json(name = "identifier")  val identifier:  String,
    @Json(name = "language")    val language:    String,
    @Json(name = "englishName") val englishName: String,
    @Json(name = "direction")   val direction:   String   // "rtl" | "ltr"
)
