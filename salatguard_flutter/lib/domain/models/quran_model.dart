class SurahMeta {
  final int number;
  final String name;
  final String englishName;
  final String englishNameTranslation;
  final String revelationType;

  const SurahMeta({
    required this.number,
    required this.name,
    required this.englishName,
    required this.englishNameTranslation,
    required this.revelationType,
  });

  factory SurahMeta.fromJson(Map<String, dynamic> j) => SurahMeta(
    number: j['number'] as int,
    name: j['name'] as String,
    englishName: j['englishName'] as String,
    englishNameTranslation: j['englishNameTranslation'] as String,
    revelationType: j['revelationType'] as String,
  );
}

class AyahPair {
  final int numberInSurah;
  final String arabic;
  final String translation;

  const AyahPair({
    required this.numberInSurah,
    required this.arabic,
    required this.translation,
  });
}

class QuranSurah {
  final SurahMeta meta;
  final List<AyahPair> ayahs;

  const QuranSurah({required this.meta, required this.ayahs});
}

class BookmarkedAyah {
  final int surahNumber;
  final String surahName;
  final int ayahNumber;
  final String arabicSnippet;

  const BookmarkedAyah({
    required this.surahNumber,
    required this.surahName,
    required this.ayahNumber,
    required this.arabicSnippet,
  });
}

class JuzAyah {
  final int chapter;
  final int verse;
  final String text;

  const JuzAyah({
    required this.chapter,
    required this.verse,
    required this.text,
  });

  factory JuzAyah.fromJson(Map<String, dynamic> j) => JuzAyah(
    chapter: j['chapter'] as int,
    verse: j['verse'] as int,
    text: j['text'] as String,
  );
}

class QuranJuz {
  final int juzNumber;
  final List<JuzAyah> ayahs;

  const QuranJuz({
    required this.juzNumber,
    required this.ayahs,
  });
}
