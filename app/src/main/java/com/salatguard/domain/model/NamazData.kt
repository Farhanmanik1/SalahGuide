package com.salatguard.domain.model

import com.salatguard.R

enum class Gender { MALE, FEMALE }

enum class PrayerType(val label: String, val totalRakah: Int) {
    FAJR("Fajr (2 Rak'ah)", 2),
    DHUHR("Dhuhr (4 Rak'ah)", 4),
    ASR("Asr (4 Rak'ah)", 4),
    MAGHRIB("Maghrib (3 Rak'ah)", 3),
    ISHA("Isha (4 Rak'ah)", 4),
    WITR("Witr (3 Rak'ah)", 3)
}

enum class NamazMode { GUIDE, PRACTICE, QUIZ }

data class NamazStep(
    val id: Int,
    val name: String,
    val arabicName: String,
    val arabicDua: String,
    val transliteration: String,
    val englishMeaning: String,
    val description: String,
    val maleNotes: String,
    val femaleNotes: String,
    val imageResId: Int,
    val repetitions: Int = 1,
    val practiceSeconds: Int = 5   // default timer duration in Practice Mode
)

object NamazSteps {

    val all: List<NamazStep> = listOf(

        NamazStep(
            id = 1,
            name = "Intention & Opening Takbeer",
            arabicName = "نِيَّة وَتَكْبِيرَةُ الْإِحْرَام",
            arabicDua = "اللَّهُ أَكْبَرُ",
            transliteration = "Allahu Akbar",
            englishMeaning = "Allah is the Greatest",
            description = "Stand upright facing the Qibla. Make the intention (niyyah) in your heart for the specific prayer. Then raise both hands with palms facing the Qibla and thumbs level with your earlobes, and say the opening Takbeer.",
            maleNotes = "Raise hands with thumbs touching the earlobes. Palms face the Qibla. Fingers together and pointing upward.",
            femaleNotes = "Raise hands to shoulder level only (not to ears). Palms face the Qibla.",
            imageResId = R.drawable.namaz_step_1_takbeer,
            practiceSeconds = 8
        ),

        NamazStep(
            id = 2,
            name = "Standing — Qiyam",
            arabicName = "قِيَام",
            arabicDua = "سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَى جَدُّكَ وَلَا إِلَهَ غَيْرُكَ",
            transliteration = "Subhanakallahumma wa bihamdika wa tabarakasmuka wa ta'ala jadduka wa la ilaha ghairuk",
            englishMeaning = "Glory be to You, O Allah, and Yours is the praise. Blessed is Your name, and exalted is Your majesty. There is no god besides You.",
            description = "After Takbeer, fold your hands and recite Thana (Subhanakal-lahumma…), then Ta'awwudh, then Bismillah, then Surah Al-Fatiha, then another Surah or at least 3 ayahs.",
            maleNotes = "Place right hand over left, with right hand gripping the left wrist. Hands positioned below the navel.",
            femaleNotes = "Place right hand over left on the chest (not below navel). Feet together.",
            imageResId = R.drawable.namaz_step_2_qiyam,
            practiceSeconds = 20
        ),

        NamazStep(
            id = 3,
            name = "Bowing — Ruku",
            arabicName = "رُكُوع",
            arabicDua = "سُبْحَانَ رَبِّيَ الْعَظِيمِ",
            transliteration = "Subhana Rabbiyal Azeem",
            englishMeaning = "Glory be to my Lord, the Most Great.",
            description = "Say Allahu Akbar while bowing down. Bow with your back straight and horizontal, both hands gripping your knees. Recite the tasbeeh at least 3 times.",
            maleNotes = "Grip the knees with fingers spread. Back is perfectly flat, parallel to the ground. Head in line with back.",
            femaleNotes = "Bend only slightly — do not make back fully horizontal. Hands rest on knees without gripping. Knees slightly bent.",
            imageResId = R.drawable.namaz_step_3_ruku,
            repetitions = 3,
            practiceSeconds = 10
        ),

        NamazStep(
            id = 4,
            name = "Rising from Ruku — Qawma",
            arabicName = "قَوْمَة",
            arabicDua = "سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ ۖ رَبَّنَا لَكَ الْحَمْدُ",
            transliteration = "Sami Allahu liman hamidah — Rabbana lakal hamd",
            englishMeaning = "Allah hears those who praise Him — Our Lord, all praise is for You.",
            description = "Rise from Ruku saying 'Sami Allahu liman hamidah', then stand fully upright and say 'Rabbana lakal hamd'. Stand still for a moment before going to Sajdah.",
            maleNotes = "Arms hang naturally at the sides when standing upright in Qawma.",
            femaleNotes = "Same as males — stand fully upright with arms at sides.",
            imageResId = R.drawable.namaz_step_4_qawma,
            practiceSeconds = 5
        ),

        NamazStep(
            id = 5,
            name = "First Prostration — Sajdah",
            arabicName = "سَجْدَة أَوَّل",
            arabicDua = "سُبْحَانَ رَبِّيَ الْأَعْلَى",
            transliteration = "Subhana Rabbiyal A'la",
            englishMeaning = "Glory be to my Lord, the Most High.",
            description = "Say Allahu Akbar and go into Sajdah. Place knees first, then hands, then forehead and nose on the ground. Seven body parts must touch the ground. Recite the tasbeeh at least 3 times.",
            maleNotes = "Forehead, nose, both palms, both knees, and all toes must touch the ground. Arms away from sides, elbows raised. Stomach not touching thighs.",
            femaleNotes = "Forehead, nose, both palms, both knees, all toes touch ground. Arms close to body and stomach resting on thighs. More contracted posture.",
            imageResId = R.drawable.namaz_step_5_sajdah,
            repetitions = 3,
            practiceSeconds = 10
        ),

        NamazStep(
            id = 6,
            name = "Sitting Between Sajdahs — Jalsa",
            arabicName = "جَلْسَة",
            arabicDua = "اللَّهُمَّ اغْفِرْ لِي",
            transliteration = "Allahummaghfirli",
            englishMeaning = "O Allah, forgive me.",
            description = "Rise from Sajdah saying Allahu Akbar and sit briefly. This sitting between the two Sajdahs is called Jalsa. Sit calmly before performing the second Sajdah.",
            maleNotes = "Sit on the left foot laid flat. Right foot upright with toes pointing toward Qibla. Both hands flat on thighs.",
            femaleNotes = "Sit with both feet pointing to the right side. Hands flat on thighs.",
            imageResId = R.drawable.namaz_step_6_jalsa,
            practiceSeconds = 5
        ),

        NamazStep(
            id = 7,
            name = "Second Prostration — Sajdah",
            arabicName = "سَجْدَة ثَانِي",
            arabicDua = "سُبْحَانَ رَبِّيَ الْأَعْلَى",
            transliteration = "Subhana Rabbiyal A'la",
            englishMeaning = "Glory be to my Lord, the Most High.",
            description = "Go into the second Sajdah exactly like the first, saying Allahu Akbar. Recite the tasbeeh at least 3 times. This completes one rak'ah.",
            maleNotes = "Identical to first Sajdah. Forehead, nose, both palms, both knees, and all toes touch the ground.",
            femaleNotes = "Same as first Sajdah. More contracted posture with arms close to body.",
            imageResId = R.drawable.namaz_step_7_sajdah2,
            repetitions = 3,
            practiceSeconds = 10
        ),

        NamazStep(
            id = 8,
            name = "First Sitting — Qa'dah Ula",
            arabicName = "قَعْدَة أُولَى",
            arabicDua = "اَلتَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ، اَلسَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ، اَلسَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِيْنَ، أَشْهَدُ أَنْ لَّا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ",
            transliteration = "At-Tahiyyatu Lillahi was-salawatu wat-tayyibatu, as-salamu alayka ayyuhan-nabiyyu wa rahmatullahi wa barakatuh, as-salamu alayna wa ala ibadil-lahis-saliheen. Ash-hadu an la ilaha illallahu wa ash-hadu anna Muhammadan abduhu wa rasuluh.",
            englishMeaning = "All greetings, prayers and goodness belong to Allah. Peace be upon you O Prophet, and the mercy of Allah and His blessings. Peace be upon us and upon the righteous servants of Allah. I bear witness that there is no god but Allah, and I bear witness that Muhammad is His servant and messenger.",
            description = "After the 2nd rak'ah in a 3 or 4 rak'ah prayer, sit and recite Attahiyyat. This is the first sitting (Qa'dah Ula). After this, rise for the remaining rak'ahs.",
            maleNotes = "Sit same as Jalsa. At 'La ilaha' raise index finger of right hand, and lower it at 'illallah'. Right hand: make a circle with thumb and middle finger, other fingers closed.",
            femaleNotes = "Sit with both feet to the right. Index finger raised at the same position as males.",
            imageResId = R.drawable.namaz_step_8_qadah,
            practiceSeconds = 15
        ),

        NamazStep(
            id = 9,
            name = "Final Sitting — Qa'dah Akhira",
            arabicName = "قَعْدَة أَخِيرَة",
            arabicDua = "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ",
            transliteration = "Allahumma salli ala Muhammadin wa ala ali Muhammadin kama sallayta ala Ibrahima wa ala ali Ibrahima innaka Hameedun Majeed.",
            englishMeaning = "O Allah, send Your blessings upon Muhammad and the family of Muhammad, as You sent blessings upon Ibrahim and the family of Ibrahim. Indeed You are Praiseworthy and Glorious.",
            description = "In the final rak'ah, after Attahiyyat recite Darood Ibrahim, then Dua-e-Masura (any short supplication). Then perform Salaam to end the prayer.",
            maleNotes = "Sit same as Qa'dah Ula. After Darood, recite Dua-e-Masura: 'Allahumma inni zalamtu nafsi zulman kathiran…'",
            femaleNotes = "Sit with both feet pointing right. Same duas as males.",
            imageResId = R.drawable.namaz_step_9_darood,
            practiceSeconds = 20
        ),

        NamazStep(
            id = 10,
            name = "Salaam — Ending the Prayer",
            arabicName = "سَلَام",
            arabicDua = "اَلسَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ",
            transliteration = "Assalamu Alaikum wa Rahmatullah",
            englishMeaning = "Peace be upon you and the mercy of Allah.",
            description = "Turn your head to the right and say the Salaam, then turn to the left and say it again. The prayer is now complete. Make dua (supplication) afterwards.",
            maleNotes = "Turn head fully to the right first, then fully to the left. Both Salaams are Wajib in the Hanafi school.",
            femaleNotes = "Same as males — turn head right then left for both Salaams.",
            imageResId = R.drawable.namaz_step_10_salaam,
            practiceSeconds = 6
        )
    )

    // Rakah structure: which steps appear in each rak'ah position
    fun stepsForRakah(rakahNum: Int, totalRakah: Int): List<NamazStep> {
        return when {
            rakahNum == 1 -> all.filter { it.id in listOf(1, 2, 3, 4, 5, 6, 7) }
            rakahNum < totalRakah -> all.filter { it.id in listOf(2, 3, 4, 5, 6, 7, 8) }
            else -> all.filter { it.id in listOf(2, 3, 4, 5, 6, 7, 9, 10) }
        }
    }

    // Quiz questions — show image, pick correct name
    val quizQuestions: List<NamazStep> get() = all.shuffled()
}
