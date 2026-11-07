#!/usr/bin/env python3
"""
Tajweed AI Dataset Builder for Google AI Studio
Author: SalahGuide Antigravity Engine
"""

import os
import json
import base64
import subprocess
import glob

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
GOLDEN_DIR = os.path.join(BASE_DIR, "golden_alafasy")
RAW_DIR = os.path.join(BASE_DIR, "raw_recordings")
OUTPUT_JSONL = os.path.join(BASE_DIR, "tajweed_tuning_dataset.jsonl")

os.makedirs(RAW_DIR, exist_ok=True)
os.makedirs(GOLDEN_DIR, exist_ok=True)

# Canonical Surah text with tashkeel
CANONICAL_AYAHS = {
    "001": {
        "name": "Al-Fatiha",
        "ayahs": {
            1: {"arabic": "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ", "words": ["بِسْمِ", "اللَّهِ", "الرَّحْمَٰنِ", "الرَّحِيمِ"]},
            2: {"arabic": "الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ", "words": ["الْحَمْدُ", "لِلَّهِ", "رَبِّ", "الْعَالَمِينَ"]},
            3: {"arabic": "الرَّحْمَٰنِ الرَّحِيمِ", "words": ["الرَّحْمَٰنِ", "الرَّحِيمِ"]},
            4: {"arabic": "مَالِكِ يَوْمِ الدِّينِ", "words": ["مَالِكِ", "يَوْمِ", "الدِّينِ"]},
            5: {"arabic": "إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ", "words": ["إِيَّاكَ", "نَعْبُدُ", "وَإِيَّاكَ", "نَسْتَعِينُ"]},
            6: {"arabic": "اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ", "words": ["اهْدِنَا", "الصِّرَاطَ", "الْمُسْتَقِيمَ"]},
            7: {"arabic": "صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ", "words": ["صِرَاطَ", "الَّذِينَ", "أَنْعَمْتَ", "عَلَيْهِمْ", "غَيْرِ", "الْمَغْضُوبِ", "عَلَيْهِمْ", "وَلَا", "الضَّالِّينَ"]},
        }
    },
    "112": {
        "name": "Al-Ikhlas",
        "ayahs": {
            1: {"arabic": "قُلْ هُوَ اللَّهُ أَحَدٌ", "words": ["قُلْ", "هُوَ", "اللَّهُ", "أَحَدٌ"]},
            2: {"arabic": "اللَّهُ الصَّمَدُ", "words": ["اللَّهُ", "الصَّمَدُ"]},
            3: {"arabic": "لَمْ يَلِدْ وَلَمْ يُولَدْ", "words": ["لَمْ", "يَلِدْ", "وَلَمْ", "يُولَدْ"]},
            4: {"arabic": "وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ", "words": ["وَلَمْ", "يَكُنْ", "لَهُ", "كُفُوًا", "أَحَدٌ"]},
        }
    },
    "113": {
        "name": "Al-Falaq",
        "ayahs": {
            1: {"arabic": "قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ", "words": ["قُلْ", "أَعُوذُ", "بِرَبِّ", "الْفَلَقِ"]},
            2: {"arabic": "مِنْ شَرِّ مَا خَلَقَ", "words": ["مِنْ", "شَرِّ", "مَا", "خَلَقَ"]},
            3: {"arabic": "وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ", "words": ["وَمِنْ", "شَرِّ", "غَاسِقٍ", "إِذَا", "وَقَبَ"]},
            4: {"arabic": "وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ", "words": ["وَمِنْ", "شَرِّ", "النَّفَّاثَاتِ", "فِي", "الْعُقَدِ"]},
            5: {"arabic": "وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ", "words": ["وَمِنْ", "شَرِّ", "حَاسِدٍ", "إِذَا", "حَسَدَ"]},
        }
    },
    "114": {
        "name": "An-Nas",
        "ayahs": {
            1: {"arabic": "قُلْ أَعُوذُ بِرَبِّ النَّاسِ", "words": ["قُلْ", "أَعُوذُ", "بِرَبِّ", "النَّاسِ"]},
            2: {"arabic": "مَلِكِ النَّاسِ", "words": ["مَلِكِ", "النَّاسِ"]},
            3: {"arabic": "إِلَٰهِ النَّاسِ", "words": ["إِلَٰهِ", "النَّاسِ"]},
            4: {"arabic": "مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ", "words": ["مِنْ", "شَرِّ", "الْوَسْوَاسِ", "الْخَنَّاسِ"]},
            5: {"arabic": "الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ", "words": ["الَّذِي", "يُوَسْوِسُ", "فِي", "صُدُورِ", "النَّاسِ"]},
            6: {"arabic": "مِنَ الْجِنَّةِ وَالنَّاسِ", "words": ["مِنَ", "الْجِنَّةِ", "وَالنَّاسِ"]},
        }
    }
}

def to_base64_wav(audio_path):
    temp_wav = "/tmp/temp_normalize_16k.wav"
    try:
        subprocess.run(
            ["ffmpeg", "-y", "-i", audio_path, "-ar", "16000", "-ac", "1", temp_wav],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=True,
        )
        with open(temp_wav, "rb") as f:
            encoded = base64.b64encode(f.read()).decode("utf-8")
        if os.path.exists(temp_wav):
            os.remove(temp_wav)
        return encoded
    except Exception as e:
        print(f"Error converting {audio_path}: {e}")
        return None

def build_golden_examples():
    """Generates ground truth 100% examples from Sheikh Alafasy audio."""
    examples = []
    print("Processing Golden Dataset (Sheikh Alafasy)...")
    for surah_code, surah_data in CANONICAL_AYAHS.items():
        surah_folder = glob.glob(os.path.join(GOLDEN_DIR, f"{surah_code}_*"))
        if not surah_folder:
            continue
        folder_path = surah_folder[0]
        for ayah_num, ayah_info in surah_data["ayahs"].items():
            wav_file = os.path.join(folder_path, f"{surah_code}{ayah_num:03d}.wav")
            if not os.path.exists(wav_file):
                continue
            b64_audio = to_base64_wav(wav_file)
            if not b64_audio:
                continue

            words_eval = [
                {"word": w, "matched": True, "status": "correct", "feedback": "Accurate pronunciation"}
                for w in ayah_info["words"]
            ]

            model_response = {
                "phonetic_audit": {
                    "letter_taa_analysis": "Accurate heavy palate seal (ط) with proper Isti'laa & Itbaaq" if "ط" in ayah_info["arabic"] else "Not in verse",
                    "letter_raa_analysis": "Accurate heavy Tafkheem on Raa" if "ر" in ayah_info["arabic"] else "Not in verse",
                    "letter_saad_analysis": "Accurate heavy whistling Saad (ص)" if "ص" in ayah_info["arabic"] else "Not in verse",
                    "letter_daad_analysis": "Accurate lateral molar Daad (ض) with Istitaalah" if "ض" in ayah_info["arabic"] else "Not in verse",
                    "letter_haa_analysis": "Accurate middle-throat friction on (ح)" if "ح" in ayah_info["arabic"] else "Not in verse",
                    "letter_ayn_analysis": "Accurate deep pharyngeal constriction on (ع)" if "ع" in ayah_info["arabic"] else "Not in verse",
                    "letter_qaaf_analysis": "Accurate deep uvular Qaaf (ق) with proper Isti'laa" if "ق" in ayah_info["arabic"] else "Not in verse"
                },
                "score": 98,
                "transcription": ayah_info["arabic"],
                "words": words_eval,
                "coach_tip": "Flawless recitation adhering to classical Tajweed principles."
            }

            prompt_text = f"Evaluate Quranic recitation of Surah {surah_data['name']} Ayah {ayah_num}: \"{ayah_info['arabic']}\". Mode: STANDARD TAJWEED EXAM."

            example = {
                "messages": [
                    {
                        "role": "user",
                        "content": [
                            {"text": prompt_text},
                            {"inline_data": {"mime_type": "audio/wav", "data": b64_audio}}
                        ]
                    },
                    {
                        "role": "model",
                        "content": [
                            {"text": json.dumps(model_response, ensure_ascii=False)}
                        ]
                    }
                ]
            }
            examples.append(example)
            print(f"  ✓ Added Golden: {surah_data['name']} Ayah {ayah_num}")
    return examples

def parse_filename(filename):
    """
    Parses naming conventions like:
    - fatiha_a6_bad_taa.m4a -> Surah 001, Ayah 6, defect on Taa
    - fatiha_a1_good.mp3 -> Surah 001, Ayah 1, good
    - fatiha_full_bad_all.wav -> Surah 001, Full Surah, severe mistakes
    """
    fn = filename.lower()
    surah_code = "001"
    if "ikhlas" in fn or "112" in fn:
        surah_code = "112"
    elif "falaq" in fn or "113" in fn:
        surah_code = "113"
    elif "nas" in fn or "114" in fn:
        surah_code = "114"
    
    ayah_num = None
    for i in range(1, 10):
        if f"_a{i}" in fn or f"_ayah{i}" in fn or f"_{i}." in fn or f"ayah_{i}" in fn:
            ayah_num = i
            break

    is_good = "good" in fn or "pass" in fn or "correct" in fn
    defect_taa = "bad_taa" in fn or "twa" in fn or "thin_t" in fn
    defect_raa = "bad_raa" in fn or "flat_r" in fn
    defect_saad = "bad_saad" in fn or "swaad" in fn or "soad" in fn or "seen" in fn
    defect_daad = "bad_daad" in fn or "dwaad" in fn or "dhaad" in fn or "daal" in fn
    defect_haa = "bad_haa" in fn or "chest_h" in fn
    defect_ayn = "bad_ayn" in fn or "ayeen" in fn or "ain" in fn or "bad_ain" in fn
    defect_qaaf = "kwaaf" in fn or "qaaf" in fn or "qaf" in fn or "kaaf" in fn or "bad_kwaaf" in fn
    defect_ya = "noqalqal" in fn or "shaddah" in fn or ("bad" in fn and "ya" in fn)
    defect_all = "bad_all" in fn or "wrong" in fn or "incorrect" in fn or "fail" in fn

    return {
        "surah_code": surah_code,
        "ayah_num": ayah_num,
        "is_good": is_good,
        "defect_taa": defect_taa,
        "defect_raa": defect_raa,
        "defect_saad": defect_saad,
        "defect_daad": defect_daad,
        "defect_haa": defect_haa,
        "defect_ayn": defect_ayn,
        "defect_qaaf": defect_qaaf,
        "defect_ya": defect_ya,
        "defect_all": defect_all,
    }

def build_raw_recordings_examples():
    """Processes friend recordings dropped into raw_recordings/"""
    examples = []
    supported_exts = (".wav", ".mp3", ".m4a", ".aac", ".ogg", ".opus")
    raw_file_paths = []
    for root, _, files in os.walk(RAW_DIR):
        for f in files:
            if any(f.lower().endswith(ext) for ext in supported_exts):
                raw_file_paths.append(os.path.join(root, f))

    if not raw_file_paths:
        print("\nNote: raw_recordings/ is currently empty.")
        print("Drop your friends' audio files in raw_recordings/ and run this script again!")
        return examples

    print(f"\nProcessing {len(raw_file_paths)} friend/community recordings in raw_recordings/...")
    for file_path in raw_file_paths:
        rf = os.path.basename(file_path)
        b64_audio = to_base64_wav(file_path)
        if not b64_audio:
            continue

        meta = parse_filename(rf)
        surah_code = meta["surah_code"]
        surah_info = CANONICAL_AYAHS.get(surah_code, CANONICAL_AYAHS["001"])
        ayah_num = meta["ayah_num"] or 1
        ayah_info = surah_info["ayahs"].get(ayah_num, surah_info["ayahs"][1])

        # If it's a good recording
        if meta["is_good"]:
            score = 92
            words_eval = [
                {"word": w, "matched": True, "status": "correct", "feedback": "Good pronunciation"}
                for w in ayah_info["words"]
            ]
            audit = {
                "letter_taa_analysis": "Pass",
                "letter_raa_analysis": "Pass",
                "letter_saad_analysis": "Pass",
                "letter_daad_analysis": "Pass",
                "letter_haa_analysis": "Pass",
                "letter_ayn_analysis": "Pass",
                "letter_qaaf_analysis": "Pass"
            }
            tip = "Good clear recitation."
        else:
            # Defect recording
            score = 28 if meta["defect_all"] else 38
            words_eval = []
            makharij_flags = []
            for w in ayah_info["words"]:
                if meta["defect_taa"] and "ط" in w:
                    words_eval.append({"word": w, "matched": False, "status": "mispronounced", "feedback": "Said thin (ت) instead of palate-sealed (ط)"})
                    makharij_flags.append("Said thin English 't' instead of heavy Taa (ط)")
                elif meta["defect_saad"] and "ص" in w:
                    words_eval.append({"word": w, "matched": False, "status": "mispronounced", "feedback": "Substituted heavy Saad (ص) with Seen (س)"})
                    makharij_flags.append("Said Seen (س) instead of Saad (ص)")
                elif meta["defect_daad"] and "ض" in w:
                    words_eval.append({"word": w, "matched": False, "status": "mispronounced", "feedback": "Substituted lateral Daad (ض) with Daal (د) or Zaa (ظ)"})
                    makharij_flags.append("Said Daal (د) or Zaa (ظ) instead of lateral Daad (ض)")
                elif meta["defect_haa"] and "ح" in w:
                    words_eval.append({"word": w, "matched": False, "status": "mispronounced", "feedback": "Said soft chest (ه) instead of middle-throat (ح)"})
                    makharij_flags.append("Said chest 'h' instead of throat Haa (ح)")
                elif meta["defect_ayn"] and "ع" in w:
                    words_eval.append({"word": w, "matched": False, "status": "mispronounced", "feedback": "Substituted deep pharyngeal Ayn (ع) with light Hamzah / flat vowel (ء/ا)"})
                    makharij_flags.append("Said flat vowel/Hamzah instead of throat-constricted Ayn (ع)")
                elif meta["defect_qaaf"] and "ق" in w:
                    words_eval.append({"word": w, "matched": False, "status": "mispronounced", "feedback": "Substituted deep uvular Qaaf (ق) with light front Kaaf (ك)"})
                    makharij_flags.append("Said light Kaaf (ك) instead of deep uvular Qaaf (ق)")
                elif meta["defect_ya"] and ("إِيَّاكَ" in w or "ي" in w):
                    words_eval.append({"word": w, "matched": False, "status": "tajweed_slip", "feedback": "Improper bounce or missing Tashdeed on Yaa (ي)"})
                    makharij_flags.append("Improper bounce/makhraj on Yaa")
                elif meta["defect_raa"] and "ر" in w:
                    words_eval.append({"word": w, "matched": False, "status": "tajweed_slip", "feedback": "Flat English 'r' without heavy Tafkheem"})
                    makharij_flags.append("Flat English 'r' lacking Tafkheem")
                elif meta["defect_all"]:
                    words_eval.append({"word": w, "matched": False, "status": "mispronounced", "feedback": "Unclear / mispronounced word"})
                else:
                    words_eval.append({"word": w, "matched": True, "status": "correct", "feedback": "Accurate"})

            audit = {
                "letter_taa_analysis": "FAIL: Said thin (ت) instead of (ط)" if meta["defect_taa"] else "Pass",
                "letter_raa_analysis": "FAIL: Flat English 'r'" if meta["defect_raa"] else "Pass",
                "letter_saad_analysis": "FAIL: Said Seen (س) instead of Saad (ص)" if meta["defect_saad"] else "Pass",
                "letter_daad_analysis": "FAIL: Said Daal (د) / Zaa (ظ) instead of Daad (ض)" if meta["defect_daad"] else "Pass",
                "letter_haa_analysis": "FAIL: Said chest (ه) instead of throat (ح)" if meta["defect_haa"] else "Pass",
                "letter_ayn_analysis": "FAIL: Missing pharyngeal constriction on (ع)" if meta["defect_ayn"] else "Pass",
                "letter_qaaf_analysis": "FAIL: Said light Kaaf (ك) instead of deep uvular Qaaf (ق)" if meta["defect_qaaf"] else "Pass",
            }
            tip = f"Focus on letter mechanics: {', '.join(makharij_flags) if makharij_flags else 'Correct pronunciation'}"

        model_response = {
            "phonetic_audit": audit,
            "score": score,
            "transcription": ayah_info["arabic"],
            "words": words_eval,
            "coach_tip": tip
        }

        prompt_text = f"Evaluate Quranic recitation of Surah {surah_info['name']} Ayah {ayah_num}: \"{ayah_info['arabic']}\". Mode: STANDARD TAJWEED EXAM."
        examples.append({
            "messages": [
                {
                    "role": "user",
                    "content": [
                        {"text": prompt_text},
                        {"inline_data": {"mime_type": "audio/wav", "data": b64_audio}}
                    ]
                },
                {
                    "role": "model",
                    "content": [
                        {"text": json.dumps(model_response, ensure_ascii=False)}
                    ]
                }
            ]
        })
        print(f"  ✓ Added Friend Recording: {rf} -> Score {score}")

    return examples

def main():
    print("==================================================")
    print("   SALAHGUIDE TAJWEED DATASET COMPILER           ")
    print("==================================================")
    
    golden_examples = build_golden_examples()
    raw_examples = build_raw_recordings_examples()

    all_examples = golden_examples + raw_examples
    print(f"\nTotal paired dataset examples: {len(all_examples)}")

    with open(OUTPUT_JSONL, "w", encoding="utf-8") as f:
        for ex in all_examples:
            f.write(json.dumps(ex, ensure_ascii=False) + "\n")

    print(f"\n✓ Generated Supervised Fine-Tuning Dataset:")
    print(f"  Path: {OUTPUT_JSONL}")
    print(f"  File Size: {os.path.getsize(OUTPUT_JSONL) / (1024*1024):.2f} MB")
    print("\nReady to upload to Google AI Studio for Free Model Tuning!")

if __name__ == "__main__":
    main()

