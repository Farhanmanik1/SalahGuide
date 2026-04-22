package com.salatguard.domain.model

import android.content.Context
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import org.json.JSONException

// ─── Models ───────────────────────────────────────────────────────────────────

data class Hadith(
    val text: String,
    val source: String,
    val idInBook: Int = 0
)

enum class HadithBook(
    val displayName: String,
    val shortName: String,
    val assetFile: String,
    val emoji: String
) {
    /**
     * Full Riyad as-Salihin (curated "best-of" ~1900 hadiths).
     * Top-level JSON array, each item has an "english" object.
     */
    RIYAD_AS_SALIHIN(
        displayName = "Riyad as-Salihin",
        shortName   = "Riyad as-Salihin",
        assetFile   = "riyad_assalihin.json",
        emoji       = "\uD83C\uDF3F"
    ),
    /**
     * 2,238 short Bukhari hadiths (one-to-two liners, ≤220 chars).
     * Pre-filtered flat JSON array: each item has "narrator", "text", "id" fields.
     */
    BUKHARI_SHORT(
        displayName = "Bukhari — Short Hadiths",
        shortName   = "Sahih al-Bukhari",
        assetFile   = "bukhari_short.json",
        emoji       = "\uD83D\uDCDA"
    )
}

// ─── Repository (singleton) ───────────────────────────────────────────────────

object HadithRepository {

    private val bookCache = mutableMapOf<HadithBook, List<Hadith>>()

    /** Returns all hadiths for a book, loading & caching from assets if needed. */
    suspend fun getAll(context: Context, book: HadithBook = HadithBook.BUKHARI_SHORT): List<Hadith> {
        bookCache[book]?.let { return it }
        return withContext(Dispatchers.IO) {
            val loaded = parseFromAssets(context, book)
            bookCache[book] = loaded
            loaded
        }
    }

    /**
     * Instant pick for the lock-screen ticker.
     * Uses whichever book is already in cache, otherwise falls back.
     */
    fun randomOrFallback(): Hadith =
        (bookCache[HadithBook.BUKHARI_SHORT]
            ?: bookCache[HadithBook.RIYAD_AS_SALIHIN])
            ?.randomOrNull()
            ?: FALLBACK_HADITHS.random()

    // ── Parsing ───────────────────────────────────────────────────────────────

    private fun parseFromAssets(context: Context, book: HadithBook): List<Hadith> {
        return try {
            val jsonText = context.assets.open(book.assetFile)
                .bufferedReader()
                .use { it.readText() }

            when (book) {
                HadithBook.BUKHARI_SHORT  -> parseFlatArray(jsonText, book)
                HadithBook.RIYAD_AS_SALIHIN -> parseEnglishWrapped(jsonText, book)
            }
        } catch (e: Exception) {
            FALLBACK_HADITHS
        }
    }

    /**
     * For bukhari_short.json — flat array of {narrator, text, id}.
     */
    private fun parseFlatArray(jsonText: String, book: HadithBook): List<Hadith> {
        val array = JSONArray(jsonText)
        val result = ArrayList<Hadith>(array.length())
        for (i in 0 until array.length()) {
            val obj      = array.optJSONObject(i) ?: continue
            val narrator = obj.optString("narrator", "").trim()
            val text     = obj.optString("text", "").trim()
            val id       = obj.optInt("id", i + 1)
            if (text.length < 10) continue
            val display  = if (narrator.isNotBlank()) "$narrator $text" else text
            result.add(Hadith(text = display, source = book.shortName, idInBook = id))
        }
        return result.ifEmpty { FALLBACK_HADITHS }
    }

    /**
     * For riyad_assalihin.json (and similar) — handles two formats:
     *   1. Top-level JSON array of objects with an "english" sub-object.
     *   2. JSON object with a "hadiths" key containing the array (same as bukhari).
     */
    private fun parseEnglishWrapped(jsonText: String, book: HadithBook): List<Hadith> {
        // Detect format: dict with "hadiths" key, or bare array
        val array: JSONArray = try {
            val obj = JSONObject(jsonText)
            obj.optJSONArray("hadiths") ?: JSONArray(jsonText)
        } catch (e: JSONException) {
            try { JSONArray(jsonText) } catch (e2: JSONException) { return FALLBACK_HADITHS }
        }

        val result = ArrayList<Hadith>(array.length())
        for (i in 0 until array.length()) {
            val obj      = array.optJSONObject(i) ?: continue
            val en       = obj.optJSONObject("english") ?: continue
            val narrator = en.optString("narrator", "").trim()
            val text     = en.optString("text", "").trim()
            val id       = obj.optInt("idInBook", i + 1)
            if (text.length < 20) continue
            val display  = if (narrator.isNotBlank()) "$narrator $text" else text
            result.add(Hadith(text = display, source = book.shortName, idInBook = id))
        }
        return result.ifEmpty { FALLBACK_HADITHS }
    }
}

// ─── Fallback (shown instantly before any asset loads) ────────────────────────

val FALLBACK_HADITHS = listOf(
    Hadith("The first matter that the slave will be brought to account for on the Day of Judgment is the prayer. If it is sound, then the rest of his deeds will be sound.", "Al-Tabarani — graded Sahih"),
    Hadith("Between a man and shirk and kufr there stands his neglect of the prayer.", "Sahih Muslim, 82"),
    Hadith("Pray as you have seen me praying.", "Sahih al-Bukhari, 631"),
    Hadith("The coolness of my eyes has been placed in prayer.", "Sunan an-Nasa\u2019i, 3940"),
    Hadith("Two words are light on the tongue, heavy on the Scale, and beloved to the Most Merciful: SubhanAllahi wa bihamdihi, SubhanAllahil-Azim.", "Sahih al-Bukhari, 6406"),
    Hadith("The best among you are those who have the best character.", "Sahih al-Bukhari, 3559"),
    Hadith("None of you truly believes until he loves for his brother what he loves for himself.", "Sahih al-Bukhari, 13"),
    Hadith("Actions are by intentions, and every person will have what he intended.", "Sahih al-Bukhari, 1"),
    Hadith("There are two blessings which many people waste: health and free time.", "Sahih al-Bukhari, 6412"),
    Hadith("Wondrous is the affair of the believer \u2014 if he is happy he thanks Allah, and if he is harmed he shows patience.", "Sahih Muslim, 2999"),
    Hadith("The example of the one who remembers Allah and the one who does not is like the living and the dead.", "Sahih al-Bukhari, 6407"),
    Hadith("Allah does not look at your forms and your wealth, but He looks at your hearts and your deeds.", "Sahih Muslim, 2564")
)
