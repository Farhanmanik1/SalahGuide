class Hadith {
  final String reference;
  final String arabic;
  final String text;
  const Hadith({required this.reference, required this.arabic, required this.text});
}

class HadithData {
  static const hadiths = [
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 1',
      arabic: 'إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ',
      text: 'Actions are but by intentions, and every person will have only what they intended.',
    ),
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 2',
      arabic: 'الدِّينُ النَّصِيحَةُ',
      text: 'Religion is sincerity (and well-wishing). We asked: To whom? He said: To Allah, His Book, His Messenger, the leaders of the Muslims and their common folk.',
    ),
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 3',
      arabic: 'مَنْ كَانَ يُؤْمِنُ بِاللَّهِ وَالْيَوْمِ الآخِرِ فَلْيَقُلْ خَيْرًا أَوْ لِيَصْمُتْ',
      text: 'Whoever believes in Allah and the Last Day, let him speak good or remain silent.',
    ),
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 4',
      arabic: 'لَا يُؤْمِنُ أَحَدُكُمْ حَتَّى يُحِبَّ لِأَخِيهِ مَا يُحِبُّ لِنَفْسِهِ',
      text: 'None of you truly believes until he loves for his brother what he loves for himself.',
    ),
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 5',
      arabic: 'أَحَبُّ الأَعْمَالِ إِلَى اللَّهِ أَدْوَمُهَا وَإِنْ قَلَّ',
      text: 'The most beloved deeds to Allah are those that are most consistent, even if they are few.',
    ),
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 6',
      arabic: 'الْمُسْلِمُ مَنْ سَلِمَ الْمُسْلِمُونَ مِنْ لِسَانِهِ وَيَدِهِ',
      text: 'A Muslim is one from whose tongue and hands other Muslims are safe.',
    ),
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 7',
      arabic: 'خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ',
      text: 'The best among you are those who learn the Quran and teach it.',
    ),
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 8',
      arabic: 'طَلَبُ الْعِلْمِ فَرِيضَةٌ عَلَى كُلِّ مُسْلِمٍ',
      text: 'Seeking knowledge is an obligation upon every Muslim.',
    ),
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 9',
      arabic: 'اتَّقِ اللَّهَ حَيْثُمَا كُنْتَ',
      text: 'Fear Allah wherever you are, follow a bad deed with a good one to erase it, and treat people with good character.',
    ),
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 10',
      arabic: 'إِنَّ اللَّهَ يُحِبُّ إِذَا عَمِلَ أَحَدُكُمْ عَمَلًا أَنْ يُتْقِنَهُ',
      text: 'Indeed Allah loves that when one of you does a deed, he does it with excellence.',
    ),
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 11',
      arabic: 'مَنْ صَمَتَ نَجَا',
      text: 'Whoever remains silent is saved.',
    ),
    Hadith(
      reference: 'Riyadh as-Salihin — Hadith 12',
      arabic: 'ابْتَغُوا الرِّزْقَ فِي خَبَايَا الأَرْضِ',
      text: 'Seek livelihood in the hidden places of the earth — meaning through honest work and effort.',
    ),
  ];
}
