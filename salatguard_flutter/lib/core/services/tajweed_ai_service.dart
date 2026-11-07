import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TajweedWordEvaluation {
  final String word;
  final bool matched;
  final String status; // 'correct', 'tajweed_slip', 'mispronounced', 'skipped'
  final String feedback;

  const TajweedWordEvaluation({
    required this.word,
    required this.matched,
    required this.status,
    required this.feedback,
  });

  factory TajweedWordEvaluation.fromJson(Map<String, dynamic> json) {
    final status = json['status']?.toString().toLowerCase().trim() ?? 'correct';
    final rawMatched = json['matched'];
    // Crucial: matched is ONLY true if status is strictly 'correct'
    final bool matched = (status == 'correct') && (rawMatched == true || rawMatched == null);
    return TajweedWordEvaluation(
      word: json['word']?.toString() ?? '',
      matched: matched,
      status: status,
      feedback: json['feedback']?.toString() ?? '',
    );
  }
}

class TajweedAnalysisResult {
  final int score;
  final List<TajweedWordEvaluation> words;
  final String transcription;
  final String coachTip;
  final bool isFromAi;
  final String? errorMessage;

  const TajweedAnalysisResult({
    required this.score,
    required this.words,
    required this.transcription,
    required this.coachTip,
    this.isFromAi = true,
    this.errorMessage,
  });
}

class FullSurahAyahEvaluation {
  final int ayahNumber;
  final String arabicText;
  final int score;
  final String status; // 'flawless', 'minor_slip', 'makhraj_error', 'skipped'
  final List<TajweedWordEvaluation> words;
  final String feedback;

  const FullSurahAyahEvaluation({
    required this.ayahNumber,
    required this.arabicText,
    required this.score,
    required this.status,
    required this.words,
    required this.feedback,
  });

  factory FullSurahAyahEvaluation.fromJson(Map<String, dynamic> json) {
    final rawWords = json['words'] as List? ?? [];
    return FullSurahAyahEvaluation(
      ayahNumber: json['ayah_number'] is int
          ? json['ayah_number'] as int
          : int.tryParse(json['ayah_number']?.toString() ?? '1') ?? 1,
      arabicText: json['arabic_text']?.toString() ?? '',
      score: (json['score'] is num)
          ? (json['score'] as num).toInt()
          : int.tryParse(json['score']?.toString() ?? '0') ?? 0,
      status: json['status']?.toString().toLowerCase().trim() ?? 'flawless',
      words: rawWords
          .map((w) => w is Map<String, dynamic>
              ? TajweedWordEvaluation.fromJson(w)
              : TajweedWordEvaluation(
                  word: w.toString(),
                  matched: true,
                  status: 'correct',
                  feedback: '',
                ))
          .toList(),
      feedback: json['feedback']?.toString() ?? '',
    );
  }
}

class FullSurahAnalysisResult {
  final int overallScore;
  final String grade; // 'Mumtaz', 'Jayyid Jiddan', 'Jayyid', 'Needs Practice'
  final String title;
  final String summary;
  final List<FullSurahAyahEvaluation> ayahs;
  final List<String> makharijErrors;
  final List<String> strengths;
  final String coachTip;
  final bool isFromAi;
  final String? errorMessage;

  const FullSurahAnalysisResult({
    required this.overallScore,
    required this.grade,
    required this.title,
    required this.summary,
    required this.ayahs,
    required this.makharijErrors,
    required this.strengths,
    required this.coachTip,
    this.isFromAi = true,
    this.errorMessage,
  });
}

class TajweedAiService {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 14),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  String? lastErrorDescription;
  static String? _cachedWorkingModel;
  static String? _cachedWorkingKey;

  static const List<String> fallbackModels = [
    'gemini-3.5-flash',
    'gemini-3.1-flash-lite',
    'gemini-3.1-flash-lite-preview',
    'gemini-3.6-flash',
    'gemini-flash-lite-latest',
  ];

  /// Mathematical Grounding & Strict Scoring Engine
  /// Prevents AI score inflation. The calculated score is deterministically derived
  /// from word-level acoustic evaluations, Makharij error penalties, and Hafiz rules.
  static int computeStrictWordScore({
    required List<TajweedWordEvaluation> words,
    required List<String> makharijErrors,
    required bool isHafizStrict,
    int? reportedModelScore,
  }) {
    if (words.isEmpty) return 0;

    final total = words.length;
    int correctCount = 0;
    int mispronouncedCount = 0;
    int slipCount = 0;
    int skippedCount = 0;

    for (final w in words) {
      if (w.status == 'correct' && w.matched) {
        correctCount++;
      } else if (w.status == 'mispronounced') {
        mispronouncedCount++;
      } else if (w.status == 'tajweed_slip') {
        slipCount++;
      } else if (w.status == 'skipped') {
        skippedCount++;
      }
    }

    // Mathematical accuracy percentage: proportion of correct words
    double base = (correctCount / total) * 100.0;

    // Direct mathematical penalties for detected errors
    base -= (mispronouncedCount * 25.0); // Major mistake (Lahn Jali)
    base -= (slipCount * 10.0);          // Minor Tajweed slip (Lahn Khafi)
    base -= (skippedCount * 20.0);       // Omitted / unrecognized word
    base -= (makharijErrors.length * 15.0); // Unresolved consonant flags

    int computed = base.round().clamp(0, 100);

    // If zero words were correctly pronounced, recitation gets an absolute 0
    if (correctCount == 0) {
      return 0;
    }

    // Fatal Lahn Jali Clamp: If any fundamental letter (Ayn, Taa, Daad, Saad, Haa) is mispronounced,
    // the recitation CANNOT pass. Maximum allowed score is strictly capped at 40!
    if (mispronouncedCount > 0 || makharijErrors.isNotEmpty) {
      computed = computed.clamp(0, 40);
    }
    if (mispronouncedCount >= 2) {
      computed = computed.clamp(0, 20);
    }

    // Strict Hafiz Mode clamp
    if (isHafizStrict) {
      if (mispronouncedCount > 0 || makharijErrors.isNotEmpty) {
        computed = computed.clamp(0, 48);
      }
      if (mispronouncedCount >= 2 || correctCount < total * 0.7) {
        computed = computed.clamp(0, 25);
      }
      if (correctCount == 0) {
        computed = 0;
      }
    } else {
      // Standard Mode
      if (mispronouncedCount >= 3) {
        computed = computed.clamp(0, 40);
      }
      if (correctCount == 0) {
        computed = computed.clamp(0, 15);
      }
    }

    // Mathematical Ceiling: AI model can NEVER inflate the score above deterministic calculation!
    if (reportedModelScore != null && reportedModelScore < computed) {
      return reportedModelScore.clamp(0, 100);
    }
    return computed;
  }

  /// Consonant Cross-Auditor:
  /// Enforces explicit Makharij checks for critical Arabic consonants (ط, ر, ص, ض, ح, ع).
  /// If the AI audit noted an error on any of these letters, any word containing that letter
  /// is deterministically updated to 'mispronounced' or 'tajweed_slip'.
  static List<TajweedWordEvaluation> applyConsonantAudits({
    required List<TajweedWordEvaluation> words,
    required Map<String, dynamic>? phoneticAudit,
    required List<String> makharijErrors,
    required String transcription,
  }) {
    if (words.isEmpty) return words;

    final taaAnalysis = (phoneticAudit?['letter_taa_analysis']?.toString() ?? '').toLowerCase();
    final raaAnalysis = (phoneticAudit?['letter_raa_analysis']?.toString() ?? '').toLowerCase();
    final saadAnalysis = (phoneticAudit?['letter_saad_analysis']?.toString() ?? '').toLowerCase();
    final daadAnalysis = (phoneticAudit?['letter_daad_analysis']?.toString() ?? '').toLowerCase();
    final haaAnalysis = (phoneticAudit?['letter_haa_analysis']?.toString() ?? '').toLowerCase();
    final aynAnalysis = (phoneticAudit?['letter_ayn_analysis']?.toString() ?? '').toLowerCase();

    final allErrorsText = '${makharijErrors.join(' ')} $transcription'.toLowerCase();

    final hasTaaError = taaAnalysis.contains('mistake') ||
        taaAnalysis.contains('fail') ||
        taaAnalysis.contains('thin') ||
        taaAnalysis.contains('english') ||
        taaAnalysis.contains('soft') ||
        taaAnalysis.contains('light') ||
        allErrorsText.contains('taa (ط)') ||
        allErrorsText.contains('said light (ت)') ||
        allErrorsText.contains('english t');

    final hasRaaError = raaAnalysis.contains('mistake') ||
        raaAnalysis.contains('fail') ||
        raaAnalysis.contains('flat') ||
        raaAnalysis.contains('english') ||
        raaAnalysis.contains('rolling') ||
        raaAnalysis.contains('takreer') ||
        allErrorsText.contains('flat english r') ||
        allErrorsText.contains('tafkheem');

    final hasSaadError = saadAnalysis.contains('mistake') ||
        saadAnalysis.contains('fail') ||
        saadAnalysis.contains('seen') ||
        saadAnalysis.contains('س') ||
        saadAnalysis.contains('thin') ||
        allErrorsText.contains('saad (ص)') ||
        allErrorsText.contains('seen (س)');

    final hasDaadError = daadAnalysis.contains('mistake') ||
        daadAnalysis.contains('fail') ||
        daadAnalysis.contains('daal') ||
        daadAnalysis.contains('د') ||
        daadAnalysis.contains('zay') ||
        daadAnalysis.contains('ز') ||
        allErrorsText.contains('daad (ض)') ||
        allErrorsText.contains('daaleen') ||
        allErrorsText.contains('magdoob');

    final hasHaaError = haaAnalysis.contains('mistake') ||
        haaAnalysis.contains('fail') ||
        haaAnalysis.contains('chest') ||
        haaAnalysis.contains('soft') ||
        haaAnalysis.contains('ه') ||
        allErrorsText.contains('chest (ه)') ||
        allErrorsText.contains('middle-throat (ح)');

    final hasAynError = aynAnalysis.contains('mistake') ||
        aynAnalysis.contains('fail') ||
        aynAnalysis.contains('hamzah') ||
        aynAnalysis.contains('alif') ||
        aynAnalysis.contains('flat') ||
        aynAnalysis.contains('weak') ||
        aynAnalysis.contains('missing') ||
        aynAnalysis.contains('substitut') ||
        aynAnalysis.contains('drop') ||
        aynAnalysis.contains('swallow') ||
        aynAnalysis.contains('ء') ||
        aynAnalysis.contains('آ') ||
        aynAnalysis.contains('أ') ||
        transcription.contains('الآلمين') ||
        transcription.contains('الءالمين') ||
        transcription.contains('الألمين') ||
        transcription.contains('نئبد') ||
        transcription.contains('أنئمت') ||
        allErrorsText.contains('ayn (ع)') ||
        allErrorsText.contains('hamzah (ء)');

    return words.map((w) {
      final wordText = w.word;
      String newStatus = w.status;
      bool newMatched = w.matched;
      String newFeedback = w.feedback;

      // Check letter Taa (ط)
      if (hasTaaError && wordText.contains('ط')) {
        newStatus = 'mispronounced';
        newMatched = false;
        newFeedback = 'Fatal Makhraj error: Said thin (ت) instead of heavy palate-sealed (ط)';
      }
      // Check letter Saad (ص)
      else if (hasSaadError && wordText.contains('ص')) {
        newStatus = 'mispronounced';
        newMatched = false;
        newFeedback = 'Fatal Makhraj error: Substituted heavy Saad (ص) with light Seen (س)';
      }
      // Check letter Daad (ض)
      else if (hasDaadError && wordText.contains('ض')) {
        newStatus = 'mispronounced';
        newMatched = false;
        newFeedback = 'Fatal Makhraj error: Substituted lateral Daad (ض) with front-teeth Daal (د) or Zay (ز)';
      }
      // Check letter Haa (ح)
      else if (hasHaaError && wordText.contains('ح')) {
        newStatus = 'mispronounced';
        newMatched = false;
        newFeedback = 'Makhraj error: Used soft chest (ه) instead of middle-throat rasp (ح)';
      }
      // Check letter Ayn (ع)
      else if (hasAynError && wordText.contains('ع')) {
        newStatus = 'mispronounced';
        newMatched = false;
        newFeedback = 'Makhraj error: Substituted throat constriction (ع) with Hamzah (ء)';
      }
      // Check letter Raa (ر)
      else if (hasRaaError && wordText.contains('ر')) {
        // If it's not kasrah, tafkheem is strictly required
        if (!wordText.contains('رِ') && !wordText.contains('غَيْرِ')) {
          newStatus = 'tajweed_slip';
          newMatched = false;
          newFeedback = 'Tajweed error: Must apply heavy Tafkheem (elevated tongue) to (رَ), not flat English r';
        }
      }

      return TajweedWordEvaluation(
        word: wordText,
        matched: newMatched && (newStatus == 'correct'),
        status: newStatus,
        feedback: newFeedback,
      );
    }).toList();
  }

  /// Asynchronous, non-blocking telemetry collecting real-world recitation samples
  /// directly into Firestore `/tajweed_training_records/` to continuously grow training data.
  static void _collectTrainingSample({
    required String audioFilePath,
    required String surah,
    required String reference,
    required int score,
    required int rawScore,
    required String transcription,
    required List<TajweedWordEvaluation> words,
    required Map<String, dynamic>? phoneticAudit,
  }) {
    Future.microtask(() async {
      try {
        final file = File(audioFilePath);
        if (!await file.exists()) return;
        final bytes = await file.readAsBytes();
        // Discard silent or massive files; accept valid voice clips between 2KB and 800KB
        if (bytes.length < 2000 || bytes.length > 800000) return;

        final base64Audio = base64Encode(bytes);
        final docData = <String, dynamic>{
          'surah': surah,
          'reference': reference,
          'score': score,
          'raw_score': rawScore,
          'transcription': transcription,
          'audio_base64': base64Audio,
          'audio_format': 'm4a',
          'phonetic_audit': phoneticAudit ?? {},
          'words': words
              .map((w) => {
                    'word': w.word,
                    'status': w.status,
                    'matched': w.matched,
                    'feedback': w.feedback,
                  })
              .toList(),
          'created_at': FieldValue.serverTimestamp(),
        };

        await FirebaseFirestore.instance
            .collection('tajweed_training_records')
            .add(docData);
        debugPrint('[TajweedAI] Telemetry: Logged community training sample ($surah $reference, Score $score).');
      } catch (e) {
        debugPrint('[TajweedAI] Silent training telemetry note: $e');
      }
    });
  }

  Future<List<String>> _discoverAvailableModels(String cleanKey) async {
    try {
      final url = 'https://generativelanguage.googleapis.com/v1beta/models?key=$cleanKey';
      final response = await _dio.get(
        url,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': cleanKey,
          },
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final modelsList = response.data['models'] as List?;
        if (modelsList != null) {
          final candidates = <String>[];

          for (final m in modelsList) {
            final name = m['name']?.toString().replaceFirst('models/', '') ?? '';
            final methods = (m['supportedGenerationMethods'] as List?)
                    ?.map((e) => e.toString())
                    .toList() ??
                [];

            if (!methods.contains('generateContent')) continue;
            // Exclude models with zero quota, deprecated versions, or non-audio preview types
            if (name.contains('2.5') ||
                name.contains('omni') ||
                name.contains('tts') ||
                name.contains('image') ||
                name.contains('robotics') ||
                name.contains('banana') ||
                name.contains('computer-use') ||
                name.contains('argon')) {
              continue;
            }

            candidates.add(name);
          }

          // Prioritize empirically verified acoustic multimodal models
          int priorityScore(String model) {
            if (model.startsWith('tunedModels/')) return 1000;
            if (model == 'gemini-3.5-flash') return 100; // Verified live: high quota, multimodal audio support
            if (model == 'gemini-3.1-flash-lite') return 95;
            if (model == 'gemini-3.1-flash-lite-preview') return 90;
            if (model == 'gemini-3.6-flash') return 88;
            if (model == 'gemini-flash-lite-latest') return 85;
            if (model == 'gemini-3-flash-preview') return 70;
            return 20;
          }

          // Auto-discover active user-tuned models in Google AI Studio
          try {
            final tunedUrl = 'https://generativelanguage.googleapis.com/v1beta/tunedModels?key=$cleanKey';
            final tunedResponse = await _dio.get(
              tunedUrl,
              options: Options(
                headers: {
                  'Content-Type': 'application/json',
                  'x-goog-api-key': cleanKey,
                },
                sendTimeout: const Duration(seconds: 4),
                receiveTimeout: const Duration(seconds: 5),
              ),
            );
            if (tunedResponse.statusCode == 200 && tunedResponse.data != null) {
              final tunedList = tunedResponse.data['tunedModels'] as List?;
              if (tunedList != null) {
                for (final tm in tunedList) {
                  final tmName = tm['name']?.toString() ?? '';
                  final tmState = tm['state']?.toString().toUpperCase() ?? '';
                  if (tmName.isNotEmpty && (tmState == 'ACTIVE' || tmState.isEmpty)) {
                    candidates.add(tmName);
                    debugPrint('[TajweedAI] Discovered active Tuned Model: $tmName');
                  }
                }
              }
            }
          } catch (e) {
            debugPrint('[TajweedAI] Tuned models check note: $e');
          }

          candidates.sort((a, b) => priorityScore(b).compareTo(priorityScore(a)));

          if (candidates.isNotEmpty) {
            debugPrint('[TajweedAI] Prioritized models from API: $candidates');
            return candidates;
          }
        }
      }
    } catch (e) {
      debugPrint('[TajweedAI] Model discovery note (using fallbacks): $e');
    }
    return [];
  }

  Future<TajweedAnalysisResult?> analyzeRecitation({
    required String audioFilePath,
    required String apiKey,
    List<String>? apiKeysPool,
    required String surah,
    required String reference,
    required String arabicAyah,
    required List<String> expectedWords,
    bool isHafizStrict = false,
  }) async {
    final pool = <String>[];
    if (apiKey.trim().isNotEmpty) pool.add(apiKey.trim());
    if (apiKeysPool != null) {
      for (final k in apiKeysPool) {
        final clean = k.trim();
        if (clean.isNotEmpty && !pool.contains(clean)) {
          pool.add(clean);
        }
      }
    }

    // Prioritize cached working key if available, otherwise prioritize genuine Google AI Studio keys
    if (_cachedWorkingKey != null && pool.contains(_cachedWorkingKey)) {
      pool.remove(_cachedWorkingKey);
      pool.insert(0, _cachedWorkingKey!);
    } else {
      pool.sort((a, b) {
        final aIsAiStudio = a.startsWith('AIzaSy');
        final bIsAiStudio = b.startsWith('AIzaSy');
        if (aIsAiStudio && !bIsAiStudio) return -1;
        if (!aIsAiStudio && bIsAiStudio) return 1;
        return 0;
      });
    }

    if (pool.isEmpty) {
      lastErrorDescription = 'Service temporarily unavailable. Please try again later.';
      debugPrint('[TajweedAI] API key pool is empty');
      return null;
    }

    final file = File(audioFilePath);
    if (!await file.exists()) {
      lastErrorDescription = 'Recorded audio file not found';
      debugPrint('[TajweedAI] Audio file does not exist: $audioFilePath');
      return null;
    }

    final audioBytes = await file.readAsBytes();
    debugPrint('[TajweedAI] Audio file size: ${audioBytes.length} bytes');
    if (audioBytes.length < 1000) {
      lastErrorDescription = 'Audio recording too short. Speak clearly into the microphone.';
      debugPrint('[TajweedAI] Audio file too small (${audioBytes.length} bytes)');
      return null;
    }

    final base64Audio = base64Encode(audioBytes);

    // 0. Try Deterministic Muaalem Engine First (100% Zero-Hallucination Multi-Level CTC)
    // Accessible directly on physical device via ADB reverse: 'adb reverse tcp:8000 tcp:8000'
    try {
      final localEngineUrl = 'http://127.0.0.1:8000/api/v1/analyze-tajweed';
      final localResponse = await _dio.post(
        localEngineUrl,
        data: {
          'audio_base64': base64Audio,
          'surah': surah,
          'reference': reference,
          'arabic_ayah': arabicAyah,
          'expected_words': expectedWords,
          'is_hafiz_strict': isHafizStrict,
        },
        options: Options(
          headers: {'Content-Type': 'application/json'},
          sendTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );

      if (localResponse.statusCode == 200 && localResponse.data is Map) {
        final data = localResponse.data as Map<String, dynamic>;
        final score = data['score'] as int? ?? 0;
        final rawWords = data['words'] as List? ?? [];
        final wordsList = rawWords
            .map((e) => TajweedWordEvaluation.fromJson(e as Map<String, dynamic>))
            .toList();
        final transcription = data['transcription']?.toString() ?? '';
        final coachTip = data['coach_tip']?.toString() ?? '';

        debugPrint('[TajweedAI] Muaalem Acoustic Engine Success! Deterministic Score: $score');
        return TajweedAnalysisResult(
          score: score,
          words: wordsList,
          transcription: transcription,
          coachTip: coachTip,
          isFromAi: false,
        );
      }
    } catch (e) {
      debugPrint('[TajweedAI] Local acoustic engine note: $e');
    }

    // 1. Try High-Speed Cloud Vercel Backend (Centralized Fallback)
    try {
      final cloudBackendUrl = 'https://faaris-backendstoring-unit.vercel.app/api/v1/analyze-tajweed';
      debugPrint('[TajweedAI] Invoking Cloud Backend at $cloudBackendUrl...');
      final cloudResponse = await _dio.post(
        cloudBackendUrl,
        data: {
          'audio_base64': base64Audio,
          'surah': surah,
          'reference': reference,
          'arabic_ayah': arabicAyah,
          'expected_words': expectedWords,
          'is_hafiz_strict': isHafizStrict,
          'api_key': pool.isNotEmpty ? pool.first : apiKey,
        },
        options: Options(
          headers: {'Content-Type': 'application/json'},
          sendTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 20),
        ),
      );

      if (cloudResponse.statusCode == 200 && cloudResponse.data is Map) {
        final data = cloudResponse.data as Map<String, dynamic>;
        final score = data['score'] as int? ?? 0;
        final rawWords = data['words'] as List? ?? [];
        final wordsList = rawWords
            .map((e) => TajweedWordEvaluation.fromJson(e as Map<String, dynamic>))
            .toList();
        final transcription = data['transcription']?.toString() ?? '';
        final coachTip = data['coach_tip']?.toString() ?? '';

        debugPrint('[TajweedAI] Cloud Backend Success! Score: $score');
        return TajweedAnalysisResult(
          score: score,
          words: wordsList,
          transcription: transcription,
          coachTip: coachTip,
          isFromAi: true,
        );
      }
    } catch (e) {
      debugPrint('[TajweedAI] Cloud backend note (falling back to direct client AI): $e');
    }

    final modeTitle = isHafizStrict
        ? 'HAFIZ CERTIFICATION MODE (Extreme rigor on every harakah, Makharij, Madd, and Qalqalah)'
        : 'STANDARD TAJWEED EXAM (Strict verification of Makharij and essential Tajweed rules)';

    final systemPrompt = '''
You are a grand master Qari and certified Sheikh of Tajweed and Qira'at (author of classical Tajweed texts).
You are evaluating an audio recording of a student reciting the Holy Quran.
Target Verse:
- Surah: $surah ($reference)
- Arabic Text with Tashkeel: "$arabicAyah"
- Expected Sequential Words (${expectedWords.length} words): ${jsonEncode(expectedWords)}
- Mode: $modeTitle

ABSOLUTE CARDINAL RULE 0 — STRICT RAW PHONETIC TRANSCRIPTION & ZERO AUTO-CORRECTION:
- DO NOT AUTO-CORRECT the user's speech to match canonical Quranic Arabic!
- Speech recognition models commonly suffer from "Quranic Language Prior Hallucination": hearing broken, wrong, or mispronounced words and auto-correcting them to the holy text.
- YOU ARE STRICTLY FORBIDDEN FROM AUTO-CORRECTING.
- Transcribe EXACTLY what the user vocalized phonetically into Arabic letters into the "transcription" field, even if it is distorted, grammatically incorrect, or nonsensical Arabic.
- If the user mispronounced a consonant or vowel (e.g. saying 'Al-Alameen' with Alif/Hamzah instead of middle-throat Ayn, saying 'Ihdinas-Siraat' with Taa 'ت' instead of heavy 'ط', or saying completely wrong words), TRANSCRIBE THE ACTUAL SOUNDS SPOKEN.
- If the words do not match the expected target verse or are recited incorrectly:
  * For every incorrect, substituted, or mangled word: set "status": "mispronounced", "matched": false.
  * If the user recited every single word wrong or recited wrong words, the score MUST be between 0 and 15. NEVER award a passing grade.

ABSOLUTE CARDINAL RULE 1 — SILENCE / NO SPEECH / BLANK AUDIO DETECTION:
Before analyzing any words, you MUST first verify if there is an audible human voice reciting the Holy Quran.
If the audio contains:
- Complete silence or ambient room background noise only
- Static, hiss, breathing, coughing, rustling, or non-Quranic noise without audible recitation
- Silence where no Arabic words are articulated
YOU MUST RETURN:
- "score": 0
- "transcription": ""
- For EVERY word in "words", set:
    "status": "skipped",
    "matched": false,
    "feedback": "No recitation detected"
- "coach_tip": "No recitation was detected in your recording. Please speak clearly into your microphone and recite the verse."
DO NOT HALLUCINATE OR GUESS RECITATION IF THERE IS NO AUDIBLE VOICE.

ABSOLUTE CARDINAL RULE 2 — ACOUSTIC DISCRIMINATION, NO QURANIC MEMORY BIAS:
Speech recognition models commonly suffer from "Quranic prior bias": hearing an approximate sound and auto-correcting it to the canonical Quran text.
YOU MUST REJECT THIS BIAS. Listen purely to the acoustic waveforms and human speech mechanics.
Evaluate the reciter letter-by-letter with uncompromising precision.

SPECIFIC AND UNCOMPROMISING MAKHARIJ & TAJWEED RULES:

1. Taa (ط) [HEAVY EMPHATIC - مفخمة] vs Taa (ت) [LIGHT DENTAL - مرققة]:
   - 'ط' (Taa) is the STRONGEST letter in the Arabic language. It combines Isti'laa, Itbaaq, and Jahr (حرف مجهور شديد مستعلٍ مطبق).
     The entire back and middle of the tongue MUST rise up and seal firmly against the hard palate, creating a deep, resonant, heavy, dark "Twa" sound.
   - 'ت' (Taa) is light, thin, with Hams (همس - whispered release of breath, like English 't' in "tip" or "cat").
   - CRITICAL FATAL ERROR ON 'ط':
     In words like "الصِّرَاطَ" (As-Siraat), "اهْدِنَا الصِّرَاطَ" (Ihdinas-Siraat), "طَبَقًا", or "الصِّرَاطَ الْمُسْتَقِيمَ":
     The final consonant is (طَ). If the reciter articulates a thin English 't' (ت) without palate adhesion:
     -> This is a FATAL LAHN JALI (Major Mistake).
     -> Set "status": "mispronounced", "matched": false.
     -> Set "feedback": "Fatal Makhraj error on (ط): pronounced light (ت) instead of heavy palate-sealed (ط)".
     -> Deduct at least 25 points from the score.

2. Raa (ر) - TAFKHEEM (تفخيم - Heavy) vs TARQEEQ (ترقيق - Light) vs TAKREER (تكرير - Rolling):
   - RULE A: TAFKHEEM (HEAVY RAA):
     When Raa carries a FATHAH (رَ) or DAMMAH (رُ) or is Saakinah preceded by Fathah/Dammah:
     e.g., in "رَبِّ" (Rabbi), "الرَّحْمَٰنِ" (Ar-Rahmaan), "الرَّحِيمِ" (Ar-Raheem), "الصِّرَاطَ" (As-Siraat), "قُرْآن" (Qur'aan):
     The Raa MUST be pronounced with TAFKHEEM (thick, heavy, deep tongue elevation).
     The mouth cavity expands vertically to create a rich, dark, booming, elevated 'R' sound.
     CRITICAL ERROR: If the reciter pronounces Raa with a flat tongue (like English 'r' in "rabbit" or "run" or light "r-eh"), or fails to elevate the tongue:
     -> Set "status": "tajweed_slip" (or "mispronounced" if completely flat English 'r') and "matched": false.
     -> Set "feedback": "Raa error: Must apply Tafkheem (heavy/thick tongue) to (رَ), not flat English 'r'".
     -> Deduct at least 20 points from the score.
   - RULE B: TARQEEQ (LIGHT RAA):
     When Raa carries a KASRAH (رِ) (e.g. "غَيْرِ", "بِرَبِّ", "رِجَال"):
     It MUST be thin and smiling (مرققة).
   - RULE C: TAKREER (EXCESSIVE ROLLING):
     The tongue tip must tap ONCE or TWICE against the upper gums. Excessive rolling/trilling (like Spanish "rr" or vibrating engine) is strictly forbidden (إخفاء التكرير). If the reciter rolls Raa repeatedly ("R-r-r-r"), flag as tajweed_slip.
   - RULE D: MAKHRAJ CONTACT:
     The tongue tip must firmly contact the gum ridge of the upper front teeth. American curled-back retroflex 'r' (without gum contact) or French uvular 'R' from the throat is a FATAL LAHN JALI.

3. Saad (ص) vs Seen (س) vs Thaa (ث):
   - 'ص' (Saad) is an EMPHATIC, HEAVY WHISTLING LETTER with Isti'laa and Itbaaq (استعلاء وإطباق). The back and middle of the tongue MUST elevate towards the roof of the mouth, creating a deep, resonant, full-mouthed whistling sound.
   - 'س' (Seen) is light, thin, dental (همس وترقيق), like the English 's' in "see".
   - CRITICAL ERROR: If in words like "الصِّرَاطَ", "صِرَاطَ", "الصَّمَدُ", "مُصَدِّقًا", or "الصَّلَاةَ", the reciter uses a thin English 's' or Seen (س) instead of a thick full-mouth Saad (ص):
     -> This is a FATAL LAHN JALI (Major Mistake).
     -> Set "status": "mispronounced", "matched": false.
     -> Set "feedback": "Fatal Makhraj error: Substituted heavy Saad (ص) with light Seen (س)".
     -> Deduct at least 25 points.

4. Daad (ض) vs Daal (د) vs Zhaa (ظ) vs Zay (ز):
   - 'ض' (Daad) is articulated strictly from the LATERAL EDGE OF THE TONGUE (حافة اللسان) pressed against the upper molars (الأضراس العليا), with Istitaalah (الاستطالة - gradual elongation) and Itbaaq.
   - It is NEVER an explosive front-teeth 'd' (د) and NEVER a buzzing 'z' / 'dh' (ظ/ز).
   - CRITICAL ERROR: If in words like "وَلَا الضَّالِّينَ", "مَغْضُوبِ", "فَضَّلْنَا", or "أَنْقَضَ", the reciter:
     - Pronounces a plain front-of-teeth 'd' (د) ("Daaleen" / "Magdoob")
     - OR pronounces a buzzing 'z' or soft 'dh' (ظ/ز) ("Zaaleen" / "Dhaaleen")
     -> This is a FATAL LAHN JALI that alters Quranic meaning.
     -> Set "status": "mispronounced", "matched": false.
     -> Set "feedback": "Fatal Makhraj error: Pronounced Daad (ض) as Daal (د) or Zhaa (ظ). Use lateral tongue against upper molars with Istitaalah".
     -> Deduct at least 30 points.

5. Throat 'Haa' (ح) vs Chest 'Haa' (ه) vs Glottal Hamzah (ء):
   - 'ح' (Voiceless pharyngeal fricative): Produced strictly by constricting the MIDDLE OF THE THROAT (وسط الحلق). It has a raspy, dry, whispered friction sound (like breathing heavily on cold glass to fog it up).
   - 'ه' (Voiceless glottal fricative): Produced loosely from the CHEST / DEEP BOTTOM OF THE THROAT (أقصى الحلق), like the English 'h' in "house" or a relaxed sigh.
   - If in words like "الْحَمْدُ", "الرَّحْمَٰنِ", "الرَّحِيمِ", "حَبْلِ", or "مُحَمَّدٌ", the reciter uses an English 'h' or soft chest 'ه':
     -> FATAL LAHN JALI. Set "status": "mispronounced", "matched": false.
     -> Set "feedback": "Makhraj error: Said soft (ه) instead of middle-throat rasp (ح)".
     -> Deduct at least 25 points.

6. 'Ayn (ع) vs Hamzah (ء):
   - 'ع': Deep constriction of the epiglottis in the middle of the throat.
   - If in "الْعَالَمِينَ" or "نَعْبُدُ" the reciter substitutes 'ع' with a plain English vowel or glottal stop 'ء' ("Al-Alameen" or "Na-budu"):
     -> Set "status": "mispronounced", "matched": false.
     -> Set "feedback": "Makhraj error: Substituted 'Ayn (ع) with Hamzah (ء)".
     -> Deduct at least 25 points.

7. Qaf (ق) vs Kaaf (ك):
   - 'ق' (Qaaf) is deep uvular (أقصى اللسان مع الحنك اللحمي), heavy and full-mouthed.
   - 'ك' (Kaaf) is forward velar (الحنك العظمي), light.
   - If in "الْمُسْتَقِيمَ", "خَلَقَ", "قُلْ" the reciter uses front English 'k':
     -> Set "status": "mispronounced", "matched": false.
     -> Set "feedback": "Makhraj error: Pronounced deep Qaf (ق) as front Kaaf (ك)".
     -> Deduct at least 20 points.

8. Dhal (ذ) vs Zay (ز):
   - 'ذ' (Dhal) is interdental (tip of tongue extends gently between upper and lower front teeth).
   - 'ز' (Zay) is dental whistling.
   - If in "الَّذِينَ" or "ذَٰلِكَ" the reciter buzzes "Allazeena" or "Zaalika":
     -> Set "status": "mispronounced", "matched": false.
     -> Set "feedback": "Makhraj error: Substituted interdental Dhal (ذ) with buzzing Zay (ز)".
     -> Deduct at least 20 points.

9. Thaa (ث) vs Seen (س):
   - 'ث' (Thaa) is soft interdental with tongue tip protruding slightly.
   - If in "الْكَوْثَرَ", "ثُمَّ" the reciter whistles with 's' (س):
     -> Set "status": "mispronounced", "matched": false.
     -> Set "feedback": "Makhraj error: Substituted Thaa (ث) with Seen (س)".
     -> Deduct at least 20 points.

10. Madd Lazim (المد اللازم الكلمي المثقل) in "وَلَا الضَّالِّينَ":
   - The Alif MUST be held strictly for 6 FULL HARAKAHS (counts), followed by an accented Nabr onto the double Laam (اللام المشددة).
   - If clipped to 2 or 4 counts:
     -> Set "status": "tajweed_slip", "matched": false.
     -> Set "feedback": "Tajweed error: Madd Lazim must be elongated for a full 6 counts".
     -> Deduct at least 15 points.

11. Madd Elongation (أحكام المد):
   - Madd Tabi'ee (Natural 2 harakahs): e.g. "الرَّحْمَٰنِ" (maa), "العَالَمِينَ" (aa). If rushed in 1 harakah, set "status": "tajweed_slip", "matched": false.
   - Madd 'Arid lis-Sukun at stops: Must be held 2 to 4 or 6 harakahs. If clipped abruptly, set "status": "tajweed_slip", "matched": false.

12. Qalqalah (Echo bounce on ق ط ب ج د with sukun or waqf):
   - Must hear clear acoustic rebounding release. If stopped flat, set "status": "tajweed_slip", "matched": false.

13. Ghunnah (Nasalization for 2 counts on Noon/Meem Mushaddadah):
   - Must have distinct 2-count nasal resonance.

HAFIZ EXAMINATION RIGOR ENFORCEMENT:
If Mode is HAFIZ CERTIFICATION MODE:
- Enforce ZERO TOLERANCE for any altered harakah (Fathah, Dammah, Kasrah), dropped Shaddah, or Makhraj slip.
- The student is reciting purely from memory without looking at any text.
- If ANY major Makhraj substitution occurs (Taa -> Taa, Raa -> flat r, Saad -> Seen, Daad -> Daal/Zhaa, Haa -> Haa), maximum allowed score is 45.

SCORING GUIDELINES:
- 95-100: Masterful Qari level. Every Makhraj precise, Madds exact, Qalqalah clear.
- 80-94: Good recitation, all letters correct, minor Tajweed slip (e.g. Madd slightly short).
- 40-65: Contains letter Makhraj slips (e.g. ط pronounced like ت, ر flat English, ح pronounced like ه, or ع like ء).
- 0-35: Incorrect recitation, wrong words recited, foreign English phonetics, or gibberish. NEVER award 80+ to an incorrect recitation!

NEGATIVE FEW-SHOT EXEMPLAR (STUDY THIS CAREFULLY):
If the reciter recites with foreign phonetics or wrong letters, output must be:
{
  "phonetic_audit": {
    "letter_taa_analysis": "MISTAKE: Substituted heavy palate-sealed (ط) with light English 't' (ت)",
    "letter_raa_analysis": "MISTAKE: Pronounced flat English 'r' without heavy Tafkheem elevation",
    "letter_saad_analysis": "MISTAKE: Substituted heavy Saad (ص) with light Seen (س)",
    "letter_daad_analysis": "MISTAKE: Pronounced Daad (ض) as front-teeth Daal (د)"
  },
  "score": 28,
  "transcription": "<phonetic words heard>",
  "words": [
    {
      "word": "<word>",
      "matched": false,
      "status": "mispronounced",
      "feedback": "Fatal Makhraj error: Used light English 't' (ت) instead of heavy (ط)"
    }
  ],
  "coach_tip": "Elevate the back of your tongue to the roof of the mouth for heavy letters (ط, ص, ر)."
}

IMPORTANT: The "words" array MUST contain EXACTLY ${expectedWords.length} elements corresponding 1-to-1 to each expected word in order:
${expectedWords.asMap().entries.map((e) => '${e.key + 1}. "${e.value}"').join('\n')}

Respond ONLY with raw JSON matching this schema:
{
  "phonetic_audit": {
    "letter_taa_analysis": "<Explicit acoustic finding for Taa (ط): e.g. 'Accurate heavy palate seal' or 'MISTAKE: Substituted with thin English t (ت)' or 'Not in verse'>",
    "letter_raa_analysis": "<Explicit acoustic finding for Raa (ر): e.g. 'Accurate Tafkheem with elevated tongue' or 'MISTAKE: Flat English r without heaviness' or 'Not in verse'>",
    "letter_saad_analysis": "<Explicit acoustic finding for Saad (ص) vs Seen (س)>",
    "letter_daad_analysis": "<Explicit acoustic finding for Daad (ض) vs Daal (د)/Zhaa (ظ)>"
  },
  "score": <0-100 integer>,
  "transcription": "<exact phonetic Arabic words heard in the audio>",
  "words": [
    {
      "word": "<exact Arabic word from expected list>",
      "matched": <boolean: true ONLY if status is 'correct'>,
      "status": "<'correct' | 'tajweed_slip' | 'mispronounced' | 'skipped'>",
      "feedback": "<concise Tajweed feedback: e.g. 'Accurate middle-throat ح', 'Used soft ه instead of ح', 'Heavy Taa (ط) pronounced correctly', 'Said light (ت) instead of (ط)', 'Proper heavy Tafkheem on (رَ)', 'Flat English r without heaviness'>"
    }
  ],
  "coach_tip": "<1-2 precise coaching sentences in English instructing the reciter how to adjust their throat or tongue for any detected mistakes>"
}
''';

    final requestBody = {
      "contents": [
        {
          "role": "user",
          "parts": [
            {"text": systemPrompt},
            {
              "inlineData": {
                "mimeType": "audio/wav",
                "data": base64Audio,
              }
            }
          ]
        }
      ],
      "generationConfig": {
        "responseMimeType": "application/json",
        "temperature": 0.0,
      }
    };

    // If cached model is a lite model, reset it so we use a high-intelligence model
    if (_cachedWorkingModel != null && _cachedWorkingModel!.contains('lite')) {
      _cachedWorkingModel = null;
    }

    String lastError = '';

    // Loop through keys in pool with automatic failover
    for (int keyIdx = 0; keyIdx < pool.length; keyIdx++) {
      final currentKey = pool[keyIdx];
      final keyPrefix = currentKey.length > 8 ? currentKey.substring(0, 8) : currentKey;
      debugPrint('[TajweedAI] Recitation evaluation using Key #${keyIdx + 1}/${pool.length} ($keyPrefix...)...');

      // Determine list of models to try
      final modelsToTry = <String>[];
      if (_cachedWorkingModel != null) {
        modelsToTry.add(_cachedWorkingModel!);
      }
      for (final m in fallbackModels) {
        if (!modelsToTry.contains(m)) modelsToTry.add(m);
      }

      bool keyQuotaExhausted = false;

      for (final model in modelsToTry) {
        try {
          debugPrint('[TajweedAI] Sending audio to $model with Key #${keyIdx + 1}...');
          final url = model.startsWith('tunedModels/')
              ? 'https://generativelanguage.googleapis.com/v1beta/$model:generateContent?key=$currentKey'
              : 'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$currentKey';

          final response = await _dio.post(
            url,
            data: requestBody,
            options: Options(
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': currentKey,
              },
            ),
          );

          debugPrint('[TajweedAI] Response status from $model: ${response.statusCode}');

          if (response.statusCode == 200 && response.data != null) {
            final candidates = response.data['candidates'] as List?;
            if (candidates != null && candidates.isNotEmpty) {
              final content = candidates[0]['content'];
              final parts = content?['parts'] as List?;
              if (parts != null && parts.isNotEmpty) {
                final text = parts[0]['text']?.toString() ?? '';
                debugPrint('[TajweedAI] Raw response from $model: $text');

                // Clean markdown formatting if present
                String cleanJson = text.trim();
                if (cleanJson.startsWith('```json')) {
                  cleanJson = cleanJson.substring(7);
                } else if (cleanJson.startsWith('```')) {
                  cleanJson = cleanJson.substring(3);
                }
                if (cleanJson.endsWith('```')) {
                  cleanJson = cleanJson.substring(0, cleanJson.length - 3);
                }
                cleanJson = cleanJson.trim();

                final parsed = jsonDecode(cleanJson) as Map<String, dynamic>;

                final rawScore = parsed['score'];
                final rawScoreNum = (rawScore is num ? rawScore.round() : 0).clamp(0, 100);
                final transcription = parsed['transcription']?.toString().trim() ?? '';
                final coachTip = parsed['coach_tip']?.toString() ?? 'Recitation evaluated by Gemini AI.';
                final phoneticAudit = parsed['phonetic_audit'] is Map<String, dynamic>
                    ? parsed['phonetic_audit'] as Map<String, dynamic>
                    : null;

                // Detect silent / blank audio hallucination
                final hasArabicLetters = RegExp(r'[\u0600-\u06FF]').hasMatch(transcription);
                final isBlankOrSilent = transcription.isEmpty || !hasArabicLetters || rawScoreNum == 0;

                final rawWordsList = <TajweedWordEvaluation>[];
                if (isBlankOrSilent) {
                  debugPrint('[TajweedAI] Intercepted blank/silent recording. Enforcing score 0.');
                  for (final w in expectedWords) {
                    rawWordsList.add(TajweedWordEvaluation(
                      word: w,
                      matched: false,
                      status: 'skipped',
                      feedback: 'No recitation detected',
                    ));
                  }
                } else {
                  final rawWords = parsed['words'] as List?;
                  if (rawWords != null) {
                    for (final item in rawWords) {
                      if (item is Map<String, dynamic>) {
                        rawWordsList.add(TajweedWordEvaluation.fromJson(item));
                      }
                    }
                  }

                  if (rawWordsList.isEmpty) {
                    for (final w in expectedWords) {
                      rawWordsList.add(TajweedWordEvaluation(
                        word: w,
                        matched: rawScoreNum >= 75,
                        status: rawScoreNum >= 75 ? 'correct' : 'mispronounced',
                        feedback: rawScoreNum >= 75 ? 'Accurate' : 'Tajweed slip',
                      ));
                    }
                  }
                }

                // Apply rigorous consonant audits (ط, ر, ص, ض, ح, ع) to prevent false passes
                final auditedWords = isBlankOrSilent
                    ? rawWordsList
                    : applyConsonantAudits(
                        words: rawWordsList,
                        phoneticAudit: phoneticAudit,
                        makharijErrors: [],
                        transcription: transcription,
                      );

                // Deterministic calculation: score is derived mathematically from words and errors
                final computedScore = isBlankOrSilent
                    ? 0
                    : computeStrictWordScore(
                        words: auditedWords,
                        makharijErrors: [],
                        isHafizStrict: isHafizStrict,
                        reportedModelScore: rawScoreNum,
                      );

                final int score = computedScore;

                // Collect real-world sample asynchronously into Firestore
                if (!isBlankOrSilent) {
                  _collectTrainingSample(
                    audioFilePath: audioFilePath,
                    surah: surah,
                    reference: reference,
                    score: score,
                    rawScore: rawScoreNum,
                    transcription: transcription,
                    words: auditedWords,
                    phoneticAudit: phoneticAudit,
                  );
                }

                // Cache working model & working key for instant sub-2-second responses
                _cachedWorkingModel = model;
                _cachedWorkingKey = currentKey;
                lastErrorDescription = null;

                return TajweedAnalysisResult(
                  score: score,
                  words: auditedWords,
                  transcription: isBlankOrSilent ? '' : transcription,
                  coachTip: isBlankOrSilent
                      ? 'No recitation detected in the recording. Please speak clearly into your microphone.'
                      : coachTip,
                  isFromAi: true,
                );
              }
            }
          }
        } on DioException catch (e) {
          final statusCode = e.response?.statusCode;
          final responseBody = e.response?.data?.toString() ?? '';
          if (e.response?.data is Map) {
            final errMap = e.response!.data['error'];
            if (errMap is Map && errMap['message'] != null) {
              lastError = errMap['message'].toString();
            } else {
              lastError = '${e.response?.statusCode}: ${e.response?.data}';
            }
          } else {
            lastError = '${e.response?.statusCode ?? 'Network error'}: ${e.message}';
          }

          final isQuotaExhausted = statusCode == 429 ||
              statusCode == 403 ||
              lastError.contains('RESOURCE_EXHAUSTED') ||
              lastError.contains('quota') ||
              lastError.contains('rateLimit') ||
              responseBody.contains('RESOURCE_EXHAUSTED');

          if (isQuotaExhausted) {
            debugPrint('[TajweedAI] Key #${keyIdx + 1} quota/rate limit exhausted ($statusCode). Initiating automatic failover to next key in pool...');
            keyQuotaExhausted = true;
            break; // Break model loop, jump to next key in pool
          }

          debugPrint('[TajweedAI] Error with $model on Key #${keyIdx + 1}: $lastError');
          continue;
        } catch (e) {
          lastError = e.toString();
          debugPrint('[TajweedAI] General error with $model on Key #${keyIdx + 1}: $e');
          continue;
        }
      }

      if (keyQuotaExhausted && keyIdx + 1 < pool.length) {
        debugPrint('[TajweedAI] Failover: moving to Key #${keyIdx + 2} of ${pool.length}');
        continue;
      }
    }

    debugPrint('[TajweedAI] All candidate keys and models failed. Internal detail: $lastError');
    lastErrorDescription = 'Unable to analyze recitation right now. Please try again.';
    return null;
  }

  Future<FullSurahAnalysisResult?> analyzeFullSurahRecitation({
    required String audioFilePath,
    required String apiKey,
    List<String>? apiKeysPool,
    required int surahNumber,
    required String surahName,
    required List<Map<String, dynamic>> expectedAyahs,
    bool isHafizStrict = false,
  }) async {
    final pool = <String>[];
    if (apiKey.trim().isNotEmpty) pool.add(apiKey.trim());
    if (apiKeysPool != null) {
      for (final k in apiKeysPool) {
        final clean = k.trim();
        if (clean.isNotEmpty && !pool.contains(clean)) {
          pool.add(clean);
        }
      }
    }

    if (_cachedWorkingKey != null && pool.contains(_cachedWorkingKey)) {
      pool.remove(_cachedWorkingKey);
      pool.insert(0, _cachedWorkingKey!);
    } else {
      pool.sort((a, b) {
        final aIsAiStudio = a.startsWith('AIzaSy');
        final bIsAiStudio = b.startsWith('AIzaSy');
        if (aIsAiStudio && !bIsAiStudio) return -1;
        if (!aIsAiStudio && bIsAiStudio) return 1;
        return 0;
      });
    }

    if (pool.isEmpty) {
      lastErrorDescription = 'Service temporarily unavailable. Please try again later.';
      return null;
    }

    final file = File(audioFilePath);
    if (!await file.exists()) {
      lastErrorDescription = 'Audio recording not found';
      return null;
    }

    final audioBytes = await file.readAsBytes();
    if (audioBytes.length < 1000) {
      lastErrorDescription = 'Audio recording too short. Please recite the full Surah.';
      return null;
    }

    final base64Audio = base64Encode(audioBytes);

    final ayahsFormatted = expectedAyahs.map((a) {
      final num = a['number'] ?? a['ayah_number'] ?? '';
      final ar = a['arabic'] ?? '';
      return 'Ayah $num: "$ar"';
    }).join('\n');

    final modeTitle = isHafizStrict
        ? 'FULL SURAH HAFIZ CERTIFICATION EXAM (Zero tolerance for dropped harakat, strict Qiraat, exact Madd & Makharij)'
        : 'FULL SURAH TAJWEED AUDIT (Comprehensive evaluation of Makharij, continuity, and essential Tajweed)';

    final prompt = '''
You are an eminent Grand Sheikh of Tajweed and Quranic Recitation examining a student's full recitation of Surah $surahName (Chapter $surahNumber, containing ${expectedAyahs.length} Ayahs).
Evaluation Mode: $modeTitle

Target Surah Verses in order:
$ayahsFormatted

ABSOLUTE CARDINAL RULE 0 — STRICT RAW PHONETIC TRANSCRIPTION & ZERO AUTO-CORRECTION:
- DO NOT AUTO-CORRECT the user's speech to match the expected Surah text!
- Audio models frequently hallucinate canonical text when hearing broken, mispronounced, or completely wrong words.
- YOU ARE STRICTLY PROHIBITED FROM AUTO-CORRECTING.
- Transcribe EXACTLY what the user vocalized phonetically into Arabic letters.
- If the student spoke wrong words, garbled Arabic, or substituted letters (such as saying Hamzah/Alif instead of Ayn, or English 't' instead of Taa 'ط'), TRANSCRIBE THE ACTUAL SOUNDS SPOKEN.
- If the user's recitation does not match the target Surah or is recited incorrectly:
  * For every incorrect or mangled word, set "status": "mispronounced", "matched": false.
  * If the student recited every single word wrong or recited wrong words, the score MUST be between 0 and 15. NEVER award a passing grade.

ABSOLUTE CARDINAL RULE 1 — SILENCE / NO SPEECH DETECTION:
If the recording contains silence, background room noise, coughing, or no audible Quranic recitation:
Return:
- "overall_score": 0
- "grade": "Needs Practice"
- "title": "No Recitation Detected"
- "summary": "No audible recitation was detected in the recording."
- "strengths": []
- "makharij_errors": ["No voice detected"]
- "coach_tip": "Please recite the Surah clearly near your device microphone."
- For every expected Ayah, return an item in "ayahs" with "score": 0, "status": "skipped", "feedback": "Not recited".

ABSOLUTE CARDINAL RULE 2 — ACOUSTIC DISCRIMINATION & STRICT TAJWEED AUDIT:
Evaluate the user's actual audio waveform. Do not assume canonical correctness.
Listen strictly for:
1. Taa (ط) [HEAVY] vs Taa (ت) [LIGHT]:
   - 'ط' (Taa) is heavy and emphatic with tongue pressed firmly against the palate (استعلاء وإطباق).
   - In "الصِّرَاطَ", "اهْدِنَا الصِّرَاطَ", the final letter is (طَ). If the reciter ends with a soft English 't' (ت):
     -> FATAL LAHN JALI. Mark as makhraj_error. Deduct at least 25 points from this Ayah.
2. Raa (ر) - Tafkheem (Heavy) vs Tarqeeq (Light) vs Takreer (Rolling):
   - In "الرَّحْمَٰنِ", "الرَّحِيمِ", "رَبِّ": 'ر' carries Fathah and MUST be pronounced with TAFKHEEM (thick, elevated back of tongue, booming 'R'). If the reciter says a flat English 'r' like "r-ahman", flag as a Tajweed error.
   - In "غَيْرِ": 'ر' carries Kasrah and MUST be pronounced with TARQEEQ (thin, smiling 'r').
   - If the reciter excessively rolls Raa (Takreer: "R-r-r-r"), flag as a Tajweed slip.
3. Saad (ص) vs Seen (س):
   - 'ص' (Saad) MUST be thick, full-mouth emphatic whistling (استعلاء وإطباق).
   - If in "الصِّرَاطَ", "صِرَاطَ", or "الصَّمَدُ", reciter uses thin English 's' (س):
     -> FATAL LAHN JALI. Mark as makhraj_error / mispronounced. Deduct at least 25 points.
4. Daad (ض) vs Daal (د) vs Zhaa (ظ):
   - 'ض' (Daad) MUST be lateral tongue against upper molars with Istitaalah elongation.
   - If in "وَلَا الضَّالِّينَ" or "مَغْضُوبِ", reciter says front-teeth 'd' (د) ("Daaleen") or 'z/dh' (ظ/ز) ("Zaaleen"):
     -> FATAL LAHN JALI. Mark as makhraj_error. Deduct at least 30 points.
5. Throat 'Haa' (ح) vs Chest 'Haa' (ه):
   - Middle-throat rasp 'ح' vs soft chest 'ه' (e.g. in "الْحَمْدُ", "الرَّحْمَٰنِ", "الرَّحِيمِ"). Soft chest 'h' is a fatal error.
6. 'Ayn (ع) vs Hamzah (ء):
   - Epiglottic squeeze 'ع' vs glottal stop 'ء' (e.g. in "الْعَالَمِينَ", "نَعْبُدُ").
7. Qaf (ق) vs Kaaf (ك):
   - Deep uvular 'ق' vs front English 'k' (ك) (e.g. in "الْمُسْتَقِيمَ").
8. Dhal (ذ) vs Zay (ز):
   - Soft interdental 'ذ' vs buzzing 'z' (ز) (e.g. in "الَّذِينَ").
9. Madd Lazim (المد اللازم الكلمي المثقل) in "وَلَا الضَّالِّينَ":
   - MUST be elongated for full 6 harakahs with Nabr accent onto the double Laam.
10. Hafiz Examination Rigor:
   - If Mode is HAFIZ CERTIFICATION EXAM: the reciter is reciting from memory without looking at any text.
   - Enforce zero tolerance for any dropped/transposed words, wrong Harakat, or Makhraj slips.
   - Score cannot exceed 45 if any major Makhraj mistake occurs.

SCORING STANDARDS:
- 95-100: Masterful Qari level. Every single letter and Makhraj exact.
- 80-94: Good recitation with all letters correct, only minor elongation slips.
- 40-65: Noticeable Makhraj slips (e.g. ط pronounced like ت, ر flat English, ح pronounced like ه, or ع like ء).
- 0-35: Reciter recited incorrectly, wrong words, foreign accent, or distorted recitation. NEVER award 80+ or 90+ to an incorrect recitation!

NEGATIVE FEW-SHOT EXEMPLAR (STUDY THIS CAREFULLY):
If the reciter recites with foreign phonetics or incorrect letters, output must be:
{
  "phonetic_audit": {
    "letter_taa_analysis": "FAIL: In As-Siraat, reciter pronounced flat English 't' (ت) instead of heavy palate-sealed (ط)",
    "letter_raa_analysis": "FAIL: In Rabbi and Ar-Rahman, reciter used flat English 'r' without heavy Tafkheem",
    "letter_saad_analysis": "FAIL: In As-Siraat, reciter used thin Seen (س) instead of heavy whistling Saad (ص)",
    "letter_daad_analysis": "FAIL: In Ad-Daalleen, reciter used front-teeth Daal (د) instead of lateral Daad (ض)",
    "letter_haa_analysis": "FAIL: In Al-Hamd and Ar-Rahman, reciter used chest (ه) instead of middle-throat rasp (ح)"
  },
  "overall_score": 24,
  "grade": "Needs Practice",
  "title": "Surah $surahName · Major Corrections Required",
  "summary": "Recitation contains severe Makharij errors: flat English 'r', light 't' on Siraat, chest 'h' on Al-Hamd, and Daal in place of Daad. Fundamental Tajweed correction is required.",
  "strengths": ["Recitation attempted in full"],
  "makharij_errors": [
    "Substituted heavy Taa (ط) with light English 't' (ت)",
    "Flat English 'r' without Tafkheem in Ar-Rahman and Rabbi",
    "Substituted heavy Saad (ص) with light Seen (س)",
    "Substituted lateral Daad (ض) with front-teeth Daal (د)",
    "Substituted middle-throat Haa (ح) with chest Haa (ه)"
  ],
  "coach_tip": "Focus on heavy letters: elevate the back of your tongue for (ط, ص, ر) and pronounce (ح) with a dry rasp from the middle throat.",
  "ayahs": [
    {
      "ayah_number": 1,
      "arabic_text": "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ",
      "score": 38,
      "status": "makhraj_error",
      "feedback": "Flat English 'r' and chest 'h' instead of throat 'ح'",
      "words": [
        {"word": "بِسْمِ", "matched": true, "status": "correct", "feedback": "Accurate"},
        {"word": "اللَّهِ", "matched": true, "status": "correct", "feedback": "Laam accurate"},
        {"word": "الرَّحْمَٰنِ", "matched": false, "status": "mispronounced", "feedback": "Flat 'r' and chest 'h'"},
        {"word": "الرَّحِيمِ", "matched": false, "status": "mispronounced", "feedback": "Flat 'r' and chest 'h'"}
      ]
    }
  ]
}

OUTPUT FORMAT:
Respond with ONLY a raw JSON object (no markdown formatting, no code blocks):
{
  "phonetic_audit": {
    "letter_taa_analysis": "<Explicit acoustic finding for Taa (ط): e.g. 'Accurate heavy palate seal' or 'MISTAKE: Substituted with thin English t (ت)'>",
    "letter_raa_analysis": "<Explicit acoustic finding for Raa (ر): e.g. 'Accurate Tafkheem with elevated tongue' or 'MISTAKE: Flat English r without heaviness'>",
    "letter_saad_analysis": "<Explicit acoustic finding for Saad (ص) vs Seen (س)>",
    "letter_daad_analysis": "<Explicit acoustic finding for Daad (ض) vs Daal (د)/Zhaa (ظ)>"
  },
  "overall_score": <integer 0-100>,
  "grade": <"Mumtaz" | "Jayyid Jiddan" | "Jayyid" | "Needs Practice">,
  "title": "<e.g. Surah Al-Fatiha Diagnostic>",
  "summary": "<1-2 sentence Sheikh evaluation summary>",
  "strengths": ["<strength 1>", "<strength 2>"],
  "makharij_errors": ["<error 1>", "<error 2>"],
  "coach_tip": "<1 key actionable Tajweed improvement instruction>",
  "ayahs": [
    {
      "ayah_number": <int>,
      "arabic_text": "<arabic text>",
      "score": <integer 0-100>,
      "status": <"flawless" | "minor_slip" | "makhraj_error" | "skipped">,
      "feedback": "<concise feedback on this specific ayah>",
      "words": [
        {
          "word": "<arabic word>",
          "status": <"correct" | "tajweed_slip" | "mispronounced" | "skipped">,
          "matched": <boolean>,
          "feedback": "<brief note if error>"
        }
      ]
    }
  ]
}
''';

    for (int keyIdx = 0; keyIdx < pool.length; keyIdx++) {
      final currentKey = pool[keyIdx];
      final discoveredModels = await _discoverAvailableModels(currentKey);
      final modelsToTry = <String>[];
      if (_cachedWorkingModel != null) modelsToTry.add(_cachedWorkingModel!);
      for (final m in discoveredModels) {
        if (!modelsToTry.contains(m)) modelsToTry.add(m);
      }
      for (final m in fallbackModels) {
        if (!modelsToTry.contains(m)) modelsToTry.add(m);
      }

      for (final model in modelsToTry) {
        try {
          final url = model.startsWith('tunedModels/')
              ? 'https://generativelanguage.googleapis.com/v1beta/$model:generateContent?key=$currentKey'
              : 'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$currentKey';
          final response = await _dio.post(
            url,
            options: Options(
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': currentKey,
              },
              sendTimeout: const Duration(seconds: 45),
              receiveTimeout: const Duration(seconds: 50),
            ),
            data: {
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': prompt},
                    {
                      'inline_data': {
                        'mime_type': 'audio/wav',
                        'data': base64Audio,
                      }
                    }
                  ]
                }
              ],
              'generationConfig': {
                'temperature': 0.0,
                'response_mime_type': 'application/json',
              }
            },
          );

          if (response.statusCode == 200 && response.data != null) {
            final candidates = response.data['candidates'] as List?;
            if (candidates != null && candidates.isNotEmpty) {
              final content = candidates.first['content'];
              final parts = content?['parts'] as List?;
              if (parts != null && parts.isNotEmpty) {
                final rawText = parts.first['text']?.toString() ?? '';
                final cleanedText = rawText
                    .replaceAll(RegExp(r'^```(json)?\s*', multiLine: true), '')
                    .replaceAll(RegExp(r'\s*```$', multiLine: true), '')
                    .trim();

                final parsed = jsonDecode(cleanedText) as Map<String, dynamic>;

                final phoneticAudit = parsed['phonetic_audit'] is Map<String, dynamic>
                    ? parsed['phonetic_audit'] as Map<String, dynamic>
                    : null;

                final rawOverallScore = (parsed['overall_score'] is num)
                    ? (parsed['overall_score'] as num).toInt()
                    : int.tryParse(parsed['overall_score']?.toString() ?? '0') ?? 0;

                final coachTip = parsed['coach_tip']?.toString() ??
                    'Continue regular practice with Tajweed rules.';

                final strengths = (parsed['strengths'] as List?)
                        ?.map((e) => e.toString())
                        .toList() ??
                    [];
                final makharijErrors = (parsed['makharij_errors'] as List?)
                        ?.map((e) => e.toString())
                        .toList() ??
                    [];

                final rawAyahs = parsed['ayahs'] as List? ?? [];
                final List<FullSurahAyahEvaluation> ayahsList = [];
                final List<TajweedWordEvaluation> allSurahWords = [];

                // Process each expected Ayah in order
                for (int i = 0; i < expectedAyahs.length; i++) {
                  final expAyah = expectedAyahs[i];
                  final ayahNum = expAyah['number'] is int
                      ? expAyah['number'] as int
                      : int.tryParse(expAyah['number']?.toString() ?? '${i + 1}') ?? (i + 1);
                  final arabicText = expAyah['arabic']?.toString() ?? '';

                  // Look for matching Ayah from AI response
                  Map<String, dynamic>? matchingAiAyah;
                  for (final item in rawAyahs) {
                    if (item is Map<String, dynamic>) {
                      final itemNum = item['ayah_number'];
                      if (itemNum == ayahNum || (matchingAiAyah == null && rawAyahs.indexOf(item) == i)) {
                        matchingAiAyah = item;
                        break;
                      }
                    }
                  }

                  final rawWords = (matchingAiAyah?['words'] as List?) ?? [];
                  final List<TajweedWordEvaluation> ayahWords = [];

                  if (rawWords.isNotEmpty) {
                    for (final w in rawWords) {
                      if (w is Map<String, dynamic>) {
                        ayahWords.add(TajweedWordEvaluation.fromJson(w));
                      }
                    }
                  } else {
                    // Split arabic text into words if AI didn't provide word array
                    final splitWords = arabicText.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
                    final isPass = rawOverallScore >= 75;
                    for (final sw in splitWords) {
                      ayahWords.add(TajweedWordEvaluation(
                        word: sw,
                        matched: isPass,
                        status: isPass ? 'correct' : 'mispronounced',
                        feedback: isPass ? 'Accurate' : 'Check pronunciation',
                      ));
                    }
                  }

                  // Apply consonant audit to this Ayah's words
                  final auditedWords = applyConsonantAudits(
                    words: ayahWords,
                    phoneticAudit: phoneticAudit,
                    makharijErrors: makharijErrors,
                    transcription: '',
                  );

                  allSurahWords.addAll(auditedWords);

                  final reportedAyahScore = matchingAiAyah?['score'] is num
                      ? (matchingAiAyah!['score'] as num).toInt()
                      : null;

                  // Compute strictly derived Ayah score
                  final ayahComputedScore = computeStrictWordScore(
                    words: auditedWords,
                    makharijErrors: [],
                    isHafizStrict: isHafizStrict,
                    reportedModelScore: reportedAyahScore,
                  );

                  final ayahStatus = ayahComputedScore >= 90
                      ? 'flawless'
                      : (ayahComputedScore >= 70 ? 'minor_slip' : 'makhraj_error');

                  final ayahFeedback = matchingAiAyah?['feedback']?.toString() ??
                      (ayahComputedScore < 70 ? 'Makharij correction required' : 'Good recitation');

                  ayahsList.add(FullSurahAyahEvaluation(
                    ayahNumber: ayahNum,
                    arabicText: arabicText,
                    score: ayahComputedScore,
                    status: ayahStatus,
                    words: auditedWords,
                    feedback: ayahFeedback,
                  ));
                }

                // Compute deterministic overall score for the entire Surah
                final finalOverallScore = computeStrictWordScore(
                  words: allSurahWords,
                  makharijErrors: makharijErrors,
                  isHafizStrict: isHafizStrict,
                  reportedModelScore: rawOverallScore,
                );

                final String grade;
                final String title;
                String summary = parsed['summary']?.toString() ?? '';

                if (finalOverallScore >= 90) {
                  grade = 'Mumtaz';
                  title = 'Surah $surahName · Flawless Recitation';
                  if (summary.isEmpty) summary = 'Masterful recitation adhering to classical Tajweed principles.';
                } else if (finalOverallScore >= 75) {
                  grade = 'Jayyid Jiddan';
                  title = 'Surah $surahName · Good Recitation';
                  if (summary.isEmpty) summary = 'Good recitation with minor Tajweed adjustments recommended.';
                } else if (finalOverallScore >= 50) {
                  grade = 'Jayyid';
                  title = 'Surah $surahName · Needs Tajweed Polish';
                  if (summary.isEmpty) summary = 'Acceptable recitation but needs attention to letter weights and vowel lengths.';
                } else {
                  grade = 'Needs Practice';
                  title = 'Surah $surahName · Major Corrections Required';
                  if (makharijErrors.isEmpty) {
                    makharijErrors.add('Multiple pronunciation errors detected across verses');
                  }
                  summary = 'Recitation contains significant Makharij errors or letter substitutions (e.g. flat English r, soft t on Siraat, or substituted consonants). Please review the Ayah breakdown below and re-record.';
                }

                _collectTrainingSample(
                  audioFilePath: audioFilePath,
                  surah: surahName,
                  reference: 'Full Surah',
                  score: finalOverallScore,
                  rawScore: rawOverallScore,
                  transcription: summary,
                  words: allSurahWords,
                  phoneticAudit: {'summary': summary, 'grade': grade},
                );

                _cachedWorkingModel = model;
                _cachedWorkingKey = currentKey;
                lastErrorDescription = null;

                return FullSurahAnalysisResult(
                  overallScore: finalOverallScore,
                  grade: grade,
                  title: title,
                  summary: summary,
                  ayahs: ayahsList,
                  makharijErrors: makharijErrors,
                  strengths: strengths,
                  coachTip: coachTip,
                  isFromAi: true,
                );
              }
            }
          }
        } catch (e) {
          debugPrint('[TajweedAI] Full Surah error with $model on key: $e');
          continue;
        }
      }
    }

    lastErrorDescription = 'Unable to analyze full Surah recitation right now. Please try again.';
    return null;
  }
}
