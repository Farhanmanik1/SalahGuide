#!/usr/bin/env python3
"""
Tajweed Deterministic Sequence Aligner & Error Classifier
Aligns predicted phonemes and 10 Sifat tracks against QPS ground truth.
Guarantees ZERO IndexError using SequenceMatcher opcodes.
"""

import difflib
from typing import Dict, List, Any, Tuple

# Mapping of Sifat attributes and their standard phonetic names in Hafs 'an 'Asim
SIFAT_RULES_DESCRIPTIONS = {
    "ghonna": {
        "mismatch": "Ghunnah Error: Missing nasalization (غنة) on Noon/Meem/Ikhfa/Idgham",
        "is_major": False
    },
    "qalqla": {
        "mismatch": "Qalqalah Error: Missing bounce/echo (قلقلة) on (ق، ط، ب، ج، د)",
        "is_major": False
    },
    "tafkheem_or_taqeeq": {
        "mismatch": "Tafkheem/Tarqeeq Error: Recited heavy letter lightly or light letter heavily (تفخيم وترقيق)",
        "is_major": False
    },
    "itbaq": {
        "mismatch": "Itbaaq Error: Tongue roof seal missing on emphatic letter (ص، ض، ط، ظ)",
        "is_major": True
    },
    "safeer": {
        "mismatch": "Safeer Error: Whistling sound missing on (ص، س، ز)",
        "is_major": False
    },
    "hams_or_jahr": {
        "mismatch": "Hams/Jahr Error: Incorrect breath release or vocal cord voicing (همس وجهر)",
        "is_major": False
    },
    "shidda_or_rakhawa": {
        "mismatch": "Shiddah/Rakhawah Error: Inappropriate stoppage or continuation of sound (شدة ورخاوة)",
        "is_major": False
    },
    "tikraar": {
        "mismatch": "Takreer Error: Excessive rolling/trilling of Raa (تكرير الراء)",
        "is_major": False
    },
    "tafashie": {
        "mismatch": "Tafash-shee Error: Spreading of breath missing on Sheen (تفشي الشين)",
        "is_major": False
    },
    "istitala": {
        "mismatch": "Istitaalah Error: Lateral elongation missing on Daad (استطالة الضاد)",
        "is_major": True
    }
}

def build_phoneme_to_word_mapping(expected_words: List[str], expected_phonemes: str) -> List[int]:
    """
    Maps each character index in expected_phonemes to its parent word index.
    Fallback distributes characters proportionally across words if lengths vary.
    """
    total_phonemes = len(expected_phonemes)
    if not expected_words or total_phonemes == 0:
        return [0] * total_phonemes

    # Character counts of original words (approximate weights)
    word_lens = [max(1, len(w)) for w in expected_words]
    total_chars = sum(word_lens)

    mapping = []
    current_idx = 0
    for w_idx, w_len in enumerate(word_lens):
        portion = int(round((w_len / total_chars) * total_phonemes))
        if w_idx == len(word_lens) - 1:
            portion = total_phonemes - len(mapping)
        for _ in range(max(1, portion)):
            if len(mapping) < total_phonemes:
                mapping.append(w_idx)

    while len(mapping) < total_phonemes:
        mapping.append(len(expected_words) - 1)

    return mapping

def diff_and_classify_recitation(
    expected_phonemes: str,
    predicted_phonemes: str,
    expected_sifat: List[Dict[str, Any]],
    predicted_sifat: List[Dict[str, Any]],
    expected_words: List[str]
) -> Dict[str, Any]:
    """
    Robust, deterministic diffing between ground-truth and acoustic model output.
    Uses SequenceMatcher opcodes to prevent any IndexError when lengths diverge.
    """
    phoneme_to_word = build_phoneme_to_word_mapping(expected_words, expected_phonemes)
    matcher = difflib.SequenceMatcher(None, expected_phonemes, predicted_phonemes)
    opcodes = matcher.get_opcodes()

    word_statuses = {idx: "correct" for idx in range(len(expected_words))}
    word_feedbacks = {idx: [] for idx in range(len(expected_words))}
    makharij_flags = {
        "letter_ayn_analysis": "Pass",
        "letter_taa_analysis": "Pass",
        "letter_saad_analysis": "Pass",
        "letter_daad_analysis": "Pass",
        "letter_haa_analysis": "Pass",
        "letter_qaaf_analysis": "Pass",
        "letter_raa_analysis": "Pass"
    }

    major_errors_count = 0
    minor_slips_count = 0
    detailed_discrepancies = []

    for tag, i1, i2, j1, j2 in opcodes:
        if tag == "equal":
            # Phonemes matched! Compare Sifat tracks safely on aligned indices
            for exp_idx, pred_idx in zip(range(i1, i2), range(j1, j2)):
                if exp_idx >= len(expected_sifat) or pred_idx >= len(predicted_sifat):
                    continue

                exp_s = expected_sifat[exp_idx]
                pred_s = predicted_sifat[pred_idx]
                phoneme_char = expected_phonemes[exp_idx]
                w_idx = phoneme_to_word[exp_idx] if exp_idx < len(phoneme_to_word) else 0

                for sifat_attr, meta in SIFAT_RULES_DESCRIPTIONS.items():
                    exp_val = str(exp_s.get(sifat_attr, "")).lower()
                    pred_val = str(pred_s.get(sifat_attr, "")).lower()

                    if exp_val and pred_val and exp_val != pred_val:
                        desc = meta["mismatch"]
                        is_major = meta["is_major"]

                        if is_major:
                            major_errors_count += 1
                            if word_statuses[w_idx] != "mispronounced":
                                word_statuses[w_idx] = "mispronounced"
                        else:
                            minor_slips_count += 1
                            if word_statuses[w_idx] == "correct":
                                word_statuses[w_idx] = "tajweed_slip"

                        word_feedbacks[w_idx].append(f"{desc} on '{phoneme_char}'")
                        detailed_discrepancies.append({
                            "type": "sifat_mismatch",
                            "sifat": sifat_attr,
                            "expected": exp_val,
                            "predicted": pred_val,
                            "phoneme": phoneme_char,
                            "word_index": w_idx
                        })

        elif tag == "replace":
            # Letter Substitution (Makhraj Error / Lahn Jali)
            for exp_idx, pred_idx in zip(range(i1, i2), range(j1, j2)):
                exp_char = expected_phonemes[exp_idx]
                pred_char = predicted_phonemes[pred_idx] if pred_idx < len(predicted_phonemes) else "?"
                w_idx = phoneme_to_word[exp_idx] if exp_idx < len(phoneme_to_word) else 0

                major_errors_count += 1
                word_statuses[w_idx] = "mispronounced"

                # Check critical Makharij letters
                if exp_char == "ع":
                    makharij_flags["letter_ayn_analysis"] = f"FAIL: Substituted middle-throat (ع) with '{pred_char}'"
                elif exp_char == "ط":
                    makharij_flags["letter_taa_analysis"] = f"FAIL: Pronounced thin '{pred_char}' instead of heavy (ط)"
                elif exp_char == "ص":
                    makharij_flags["letter_saad_analysis"] = f"FAIL: Substituted heavy (ص) with '{pred_char}'"
                elif exp_char == "ض":
                    makharij_flags["letter_daad_analysis"] = f"FAIL: Lateral Daad (ض) replaced with '{pred_char}'"
                elif exp_char == "ح":
                    makharij_flags["letter_haa_analysis"] = f"FAIL: Middle-throat (ح) replaced with chest '{pred_char}'"
                elif exp_char == "ق":
                    makharij_flags["letter_qaaf_analysis"] = f"FAIL: Deep Qaaf (ق) replaced with '{pred_char}'"

                word_feedbacks[w_idx].append(f"Makhraj Error: Said '{pred_char}' instead of '{exp_char}'")
                detailed_discrepancies.append({
                    "type": "letter_substitution",
                    "expected": exp_char,
                    "predicted": pred_char,
                    "word_index": w_idx
                })

        elif tag == "delete":
            # Dropped letter or shortened Madd (Madd shortening)
            for exp_idx in range(i1, i2):
                exp_char = expected_phonemes[exp_idx]
                w_idx = phoneme_to_word[exp_idx] if exp_idx < len(phoneme_to_word) else 0

                # If the deleted token is a Madd vowel extension
                if exp_char in ["a", "u", "i", "A", "U", "I", "ا", "و", "ي"]:
                    minor_slips_count += 1
                    if word_statuses[w_idx] == "correct":
                        word_statuses[w_idx] = "tajweed_slip"
                    word_feedbacks[w_idx].append("Madd shortening: Hold vowel elongation for full counts")
                else:
                    major_errors_count += 1
                    word_statuses[w_idx] = "mispronounced"
                    word_feedbacks[w_idx].append(f"Dropped letter: Missed '{exp_char}'")

                    if exp_char == "ع":
                        makharij_flags["letter_ayn_analysis"] = "FAIL: Letter (ع) was completely dropped"
                    elif exp_char == "ط":
                        makharij_flags["letter_taa_analysis"] = "FAIL: Letter (ط) was dropped"

        elif tag == "insert":
            # Extra letter / over-elongation
            for pred_idx in range(j1, j2):
                pred_char = predicted_phonemes[pred_idx]
                # Associate with nearest expected word
                w_idx = min(len(expected_words) - 1, phoneme_to_word[min(i1, len(phoneme_to_word) - 1)] if phoneme_to_word else 0)
                minor_slips_count += 1
                if word_statuses[w_idx] == "correct":
                    word_statuses[w_idx] = "tajweed_slip"
                word_feedbacks[w_idx].append(f"Extra articulation: Added unneeded sound '{pred_char}'")

    # Construct final Word Evaluation array for Flutter
    words_list = []
    matched_words = 0

    for idx, expected_word in enumerate(expected_words):
        st = word_statuses[idx]
        fb_list = word_feedbacks[idx]
        is_matched = (st == "correct")

        if is_matched:
            matched_words += 1
            feedback_str = "Accurate"
        else:
            feedback_str = "; ".join(fb_list[:2]) if fb_list else "Tajweed correction needed"

        words_list.append({
            "word": expected_word,
            "status": st,
            "matched": is_matched,
            "feedback": feedback_str
        })

    # Mathematical Deterministic Score (Zero Inflation)
    total_words = max(1, len(expected_words))
    ratio = matched_words / total_words

    # If user recited wrong words or gibberish:
    if matched_words == 0 or matcher.ratio() < 0.20:
        final_score = 0
        coach_tip = "Recitation mismatch: Spoken sounds do not match the expected verse."
        for w in words_list:
            w["status"] = "mispronounced"
            w["matched"] = False
            w["feedback"] = "Spoken sound does not match this word"
    else:
        calc = (ratio * 100.0) - (major_errors_count * 20.0) - (minor_slips_count * 5.0)
        if major_errors_count > 0:
            calc = min(calc, 40.0)
        if major_errors_count >= 2:
            calc = min(calc, 20.0)
        final_score = max(0, min(100, int(round(calc))))

        if major_errors_count > 0:
            coach_tip = "Pay close attention to your Makharij (letter articulation points)."
        elif minor_slips_count > 0:
            coach_tip = "Good recitation! Focus on perfecting Ghunnah and Madd durations."
        else:
            coach_tip = "Mumtaz! Flawless recitation according to Hafs 'an 'Asim rules."

    return {
        "score": final_score,
        "transcription": predicted_phonemes,
        "expected_phonemes": expected_phonemes,
        "coach_tip": coach_tip,
        "words": words_list,
        "phonetic_audit": makharij_flags,
        "details_count": {
            "major_errors": major_errors_count,
            "minor_slips": minor_slips_count,
            "phoneme_similarity_ratio": round(matcher.ratio(), 3)
        }
    }

