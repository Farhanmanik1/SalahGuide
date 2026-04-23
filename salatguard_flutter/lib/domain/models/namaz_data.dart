class NamazStep {
  final int id;
  final String name;
  final String arabicName;
  final String arabicDua;
  final String transliteration;
  final String englishMeaning;
  final String description;
  final String maleNotes;
  final String femaleNotes;
  final String imageName;
  final int practiceSeconds;

  const NamazStep({
    required this.id, required this.name, required this.arabicName,
    required this.arabicDua, required this.transliteration,
    required this.englishMeaning, required this.description,
    required this.maleNotes, required this.femaleNotes,
    required this.imageName, this.practiceSeconds = 5,
  });
}

class NamazSteps {
  static const all = [
    NamazStep(
      id: 1, name: 'Intention & Opening Takbeer', arabicName: 'نِيَّة وَتَكْبِيرَةُ الْإِحْرَام',
      arabicDua: 'اللَّهُ أَكْبَرُ', transliteration: 'Allahu Akbar',
      englishMeaning: 'Allah is the Greatest',
      description: 'Stand upright facing the Qibla. Make intention in your heart, raise hands to earlobes, say Takbeer.',
      maleNotes: 'Thumbs touch earlobes. Fingers together pointing upward.',
      femaleNotes: 'Raise hands to shoulder level only.',
      imageName: 'namaz_step_1_takbeer', practiceSeconds: 8,
    ),
    NamazStep(
      id: 2, name: 'Standing — Qiyam', arabicName: 'قِيَام',
      arabicDua: 'سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَى جَدُّكَ',
      transliteration: 'Subhanakallahumma wa bihamdika wa tabarakasmuka wa ta\'ala jadduka',
      englishMeaning: 'Glory be to You O Allah, and Yours is the praise. Blessed is Your name.',
      description: 'Fold hands and recite Thana, then Surah Al-Fatiha and another Surah.',
      maleNotes: 'Right hand over left wrist, below navel.',
      femaleNotes: 'Hands placed on chest, feet together.',
      imageName: 'namaz_step_2_qiyam', practiceSeconds: 20,
    ),
    NamazStep(
      id: 3, name: 'Bowing — Ruku', arabicName: 'رُكُوع',
      arabicDua: 'سُبْحَانَ رَبِّيَ الْعَظِيمِ', transliteration: 'Subhana Rabbiyal Azeem',
      englishMeaning: 'Glory be to my Lord, the Most Great.',
      description: 'Say Allahu Akbar and bow. Back flat, hands on knees. Recite 3 times.',
      maleNotes: 'Back perfectly horizontal, fingers spread on knees.',
      femaleNotes: 'Slight bow only, hands on knees without gripping.',
      imageName: 'namaz_step_3_ruku', practiceSeconds: 10,
    ),
    NamazStep(
      id: 4, name: 'Rising from Ruku — Qawma', arabicName: 'قَوْمَة',
      arabicDua: 'سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ ۖ رَبَّنَا لَكَ الْحَمْدُ',
      transliteration: 'Sami Allahu liman hamidah — Rabbana lakal hamd',
      englishMeaning: 'Allah hears those who praise Him — Our Lord, all praise is for You.',
      description: 'Rise saying Sami Allahu, stand fully upright, say Rabbana lakal hamd.',
      maleNotes: 'Arms hang at sides when standing.',
      femaleNotes: 'Same — stand fully upright.',
      imageName: 'namaz_step_4_qawma', practiceSeconds: 5,
    ),
    NamazStep(
      id: 5, name: 'First Prostration — Sajdah', arabicName: 'سَجْدَة أَوَّل',
      arabicDua: 'سُبْحَانَ رَبِّيَ الْأَعْلَى', transliteration: 'Subhana Rabbiyal A\'la',
      englishMeaning: 'Glory be to my Lord, the Most High.',
      description: 'Say Allahu Akbar and prostrate. Forehead, nose, palms, knees and toes on ground. Recite 3 times.',
      maleNotes: 'Elbows raised, stomach not touching thighs.',
      femaleNotes: 'Arms close to body, stomach resting on thighs.',
      imageName: 'namaz_step_5_sajdah', practiceSeconds: 10,
    ),
    NamazStep(
      id: 6, name: 'Sitting Between Sajdahs — Jalsa', arabicName: 'جَلْسَة',
      arabicDua: 'اللَّهُمَّ اغْفِرْ لِي', transliteration: 'Allahummaghfirli',
      englishMeaning: 'O Allah, forgive me.',
      description: 'Rise from Sajdah and sit briefly before second Sajdah.',
      maleNotes: 'Sit on left foot, right foot upright. Hands flat on thighs.',
      femaleNotes: 'Both feet pointing to the right. Hands on thighs.',
      imageName: 'namaz_step_6_jalsa', practiceSeconds: 5,
    ),
    NamazStep(
      id: 7, name: 'Second Prostration — Sajdah', arabicName: 'سَجْدَة ثَانِي',
      arabicDua: 'سُبْحَانَ رَبِّيَ الْأَعْلَى', transliteration: 'Subhana Rabbiyal A\'la',
      englishMeaning: 'Glory be to my Lord, the Most High.',
      description: 'Second prostration identical to first. This completes one rak\'ah.',
      maleNotes: 'Same as first Sajdah.',
      femaleNotes: 'Same contracted posture as first Sajdah.',
      imageName: 'namaz_step_7_sajdah2', practiceSeconds: 10,
    ),
    NamazStep(
      id: 8, name: 'First Sitting — Qa\'dah Ula', arabicName: 'قَعْدَة أُولَى',
      arabicDua: 'اَلتَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ...',
      transliteration: 'At-Tahiyyatu Lillahi was-salawatu wat-tayyibatu...',
      englishMeaning: 'All greetings, prayers and goodness belong to Allah.',
      description: 'After 2nd rak\'ah, sit and recite Attahiyyat. Then rise for remaining rak\'ahs.',
      maleNotes: 'Raise index finger at "La ilaha", lower at "illallah".',
      femaleNotes: 'Both feet to right. Same finger movement.',
      imageName: 'namaz_step_8_qadah', practiceSeconds: 15,
    ),
    NamazStep(
      id: 9, name: 'Final Sitting — Qa\'dah Akhira', arabicName: 'قَعْدَة أَخِيرَة',
      arabicDua: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ...',
      transliteration: 'Allahumma salli ala Muhammadin wa ala ali Muhammadin...',
      englishMeaning: 'O Allah, send blessings upon Muhammad and the family of Muhammad.',
      description: 'After Attahiyyat recite Darood Ibrahim then Dua-e-Masura.',
      maleNotes: 'Same sitting as Qa\'dah Ula. Recite Dua-e-Masura after Darood.',
      femaleNotes: 'Same duas as males.',
      imageName: 'namaz_step_9_darood', practiceSeconds: 20,
    ),
    NamazStep(
      id: 10, name: 'Salaam — Ending Prayer', arabicName: 'سَلَام',
      arabicDua: 'اَلسَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ',
      transliteration: 'Assalamu Alaikum wa Rahmatullah',
      englishMeaning: 'Peace be upon you and the mercy of Allah.',
      description: 'Turn head right and say Salaam, then turn left and say Salaam.',
      maleNotes: 'Turn head fully right then fully left.',
      femaleNotes: 'Same — both Salaams are Wajib.',
      imageName: 'namaz_step_10_salaam', practiceSeconds: 6,
    ),
  ];
}
