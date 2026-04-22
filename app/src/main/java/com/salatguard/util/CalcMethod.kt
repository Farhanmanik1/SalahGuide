package com.salatguard.util

/**
 * Aladhan API prayer time calculation methods.
 *
 * The integer [id] maps directly to the `method` query parameter in the
 * Aladhan API: https://api.aladhan.com/v1/methods
 *
 * Default for SalatGuard: [KARACHI] (University of Islamic Sciences, Karachi)
 */
enum class CalcMethod(val id: Int, val displayName: String) {
    SHAFI(id = 0, displayName = "Shafi (Standard)"),
    KARACHI(id = 1, displayName = "University of Islamic Sciences, Karachi"),
    ISNA(id = 2, displayName = "Islamic Society of North America (ISNA)"),
    MWL(id = 3, displayName = "Muslim World League (MWL)"),
    MAKKAH(id = 4, displayName = "Umm Al-Qura University, Makkah"),
    EGYPT(id = 5, displayName = "Egyptian General Authority of Survey"),
    TEHRAN(id = 7, displayName = "Institute of Geophysics, University of Tehran"),
    GULF(id = 8, displayName = "Gulf Region"),
    KUWAIT(id = 9, displayName = "Kuwait"),
    QATAR(id = 10, displayName = "Qatar"),
    SINGAPORE(id = 11, displayName = "Majlis Ugama Islam Singapura, Singapore"),
    FRANCE(id = 12, displayName = "Union Organization Islamic de France"),
    TURKEY(id = 13, displayName = "Diyanet İşleri Başkanlığı, Turkey"),
    RUSSIA(id = 14, displayName = "Spiritual Administration of Muslims of Russia"),
    MOONSIGHTING(id = 15, displayName = "Moonsighting Committee Worldwide"),
    DUBAI(id = 16, displayName = "Dubai (experimental)");

    companion object {
        val DEFAULT = KARACHI

        fun fromId(id: Int): CalcMethod =
            entries.firstOrNull { it.id == id } ?: DEFAULT
    }
}
