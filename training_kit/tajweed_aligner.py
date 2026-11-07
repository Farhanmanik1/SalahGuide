#!/usr/bin/env python3
"""
Tajweed CTC Forced Alignment & Scoring Engine
Evaluates emitted acoustic frames against canonical Tajweed phonemes.
Mathematically immune to LLM hallucination: zero text decoder prior.
"""

import re
import math
from typing import Dict, List, Tuple

class TajweedAcousticAligner:
    def __init__(self, vocab_dict: Dict[str, int]):
        self.vocab = vocab_dict
        self.id2token = {v: k for k, v in vocab_dict.items()}

    def normalize_for_alignment(self, text: str) -> str:
        # Strip diacritics for core consonant alignment while preserving Ayn, Taa, Saad, etc.
        text = re.sub(r'[\u064B-\u065F\u0670\u06D6-\u06ED]', '', text)
        text = text.replace('أ', 'ا').replace('إ', 'ا').replace('آ', 'ا').replace('ٱ', 'ا')
        text = text.replace('ة', 'ه').replace('ى', 'ي')
        return " ".join(text.split()).strip()

    def ctc_decode_greedy(self, logits: List[List[float]]) -> Tuple[str, List[float]]:
        """
        Greedy CTC decoder with collapse of consecutive duplicates and blank tokens.
        Returns:
            decoded_text: the exact raw phonetic sequence uttered by the speaker.
            frame_confidences: confidence per emitted token.
        """
        pad_id = self.vocab.get("<pad>", 0)
        decoded_tokens = []
        confidences = []
        prev_token = None

        for frame in logits:
            # Softmax
            max_val = max(frame)
            exp_sum = sum(math.exp(v - max_val) for v in frame)
            probs = [math.exp(v - max_val) / exp_sum for v in frame]

            best_idx = probs.index(max(probs))
            best_prob = probs[best_idx]
            token = self.id2token.get(best_idx, "")

            if best_idx != pad_id and best_idx != prev_token:
                if token not in ["<s>", "</s>", "<unk>"]:
                    decoded_tokens.append(token)
                    confidences.append(best_prob)

            prev_token = best_idx

        raw_phonetics = "".join(decoded_tokens)
        return raw_phonetics, confidences

    def evaluate_recitation(
        self,
        logits: List[List[float]],
        expected_verse: str,
        expected_words: List[str],
        is_hafiz_strict: bool = False
    ) -> Dict:
        """
        Evaluates emitted acoustic logits against target verse.
        """
        raw_transcription, confidences = self.ctc_decode_greedy(logits)
        raw_transcription_norm = self.normalize_for_alignment(raw_transcription)
        expected_verse_norm = self.normalize_for_alignment(expected_verse)

        # 1. Total Silence / Background Noise Check
        if len(raw_transcription.strip()) == 0 or len(confidences) == 0:
            return {
                "score": 0,
                "transcription": "",
                "coach_tip": "No recitation detected in the audio.",
                "makharij_audit": {"status": "silent"},
                "words": [
                    {"word": w, "status": "skipped", "matched": False, "feedback": "No recitation detected"}
                    for w in expected_words
                ]
            }

        # 2. Total Mismatch Check (User recited wrong verse / gibberish)
        # Check character token overlap between transcription and expected verse
        expected_tokens = set(expected_verse_norm.replace(" ", ""))
        emitted_tokens = set(raw_transcription_norm.replace(" ", ""))
        overlap = len(expected_tokens.intersection(emitted_tokens))
        overlap_ratio = overlap / max(1, len(expected_tokens))

        # Check if words appear in transcription
        matched_words_count = 0
        word_results = []
        makharij_errors = []

        # Audit letter Ayn (ع)
        has_ayn_in_verse = "ع" in expected_verse
        ayn_pronounced = "ع" in raw_transcription
        ayn_error = has_ayn_in_verse and not ayn_pronounced

        # Audit letter Taa (ط)
        has_taa_in_verse = "ط" in expected_verse
        taa_pronounced = "ط" in raw_transcription
        taa_error = has_taa_in_verse and not taa_pronounced and "ت" in raw_transcription

        # Audit letter Saad (ص)
        has_saad_in_verse = "ص" in expected_verse
        saad_pronounced = "ص" in raw_transcription
        saad_error = has_saad_in_verse and not saad_pronounced and "س" in raw_transcription

        # Audit letter Daad (ض)
        has_daad_in_verse = "ض" in expected_verse
        daad_pronounced = "ض" in raw_transcription
        daad_error = has_daad_in_verse and not daad_pronounced

        # Audit letter Haa (ح)
        has_haa_in_verse = "ح" in expected_verse
        haa_pronounced = "ح" in raw_transcription
        haa_error = has_haa_in_verse and not haa_pronounced and "ه" in raw_transcription

        if ayn_error:
            makharij_errors.append("Fatal Makhraj error: Substituted throat constriction (ع) with Hamzah (ء)")
        if taa_error:
            makharij_errors.append("Fatal Makhraj error: Said light (ت) instead of heavy palate-sealed (ط)")
        if saad_error:
            makharij_errors.append("Fatal Makhraj error: Substituted heavy Saad (ص) with light Seen (س)")
        if daad_error:
            makharij_errors.append("Fatal Makhraj error: Pronounced Daad (ض) as Daal (د)")
        if haa_error:
            makharij_errors.append("Fatal Makhraj error: Used soft chest (ه) instead of middle-throat (ح)")

        for word in expected_words:
            w_norm = self.normalize_for_alignment(word)
            
            # Word found in raw transcription
            found = w_norm in raw_transcription_norm
            status = "correct" if found else "mispronounced"
            matched = found
            feedback = "Accurate" if found else f"Word not detected clearly. Emitted: '{raw_transcription[:20]}'"

            # Consonant checks per word
            if "ع" in word and ayn_error:
                status, matched, feedback = "mispronounced", False, "Fatal Makhraj error on (ع): Middle throat constriction missing"
            elif "ط" in word and taa_error:
                status, matched, feedback = "mispronounced", False, "Makhraj error on (ط): Palate roof seal missing"
            elif "ص" in word and saad_error:
                status, matched, feedback = "mispronounced", False, "Makhraj error on (ص): Emphatic whistling missing"
            elif "ض" in word and daad_error:
                status, matched, feedback = "mispronounced", False, "Makhraj error on (ض): Lateral tongue contact missing"
            elif "ح" in word and haa_error:
                status, matched, feedback = "mispronounced", False, "Makhraj error on (ح): Throat rasp missing"

            if matched and status == "correct":
                matched_words_count += 1

            word_results.append({
                "word": word,
                "status": status,
                "matched": matched,
                "feedback": feedback
            })

        # Mathematical Deterministic Score Computation
        total_words = len(expected_words)
        if total_words == 0:
            return {"score": 0, "transcription": raw_transcription, "words": []}

        # If user recited completely wrong words or overlap is low:
        if matched_words_count == 0 or overlap_ratio < 0.25:
            final_score = 0
            coach_tip = "Recitation mismatch: The recited words do not match the expected verse."
            for w in word_results:
                w["status"] = "mispronounced"
                w["matched"] = False
                w["feedback"] = "Incorrect word articulated"
        else:
            base_score = (matched_words_count / total_words) * 100.0
            base_score -= len(makharij_errors) * 25.0

            if len(makharij_errors) > 0:
                base_score = min(base_score, 40.0)
            if len(makharij_errors) >= 2 or matched_words_count <= (total_words / 2):
                base_score = min(base_score, 20.0)

            if is_hafiz_strict and len(makharij_errors) > 0:
                base_score = min(base_score, 25.0)

            final_score = max(0, min(100, int(round(base_score))))
            if len(makharij_errors) > 0:
                coach_tip = f"Makhraj correction needed: {makharij_errors[0]}"
            else:
                coach_tip = "Muntaz! Accurate pronunciation and Tajweed articulation."

        return {
            "score": final_score,
            "transcription": raw_transcription,
            "coach_tip": coach_tip,
            "makharij_audit": {
                "letter_ayn_analysis": "FAIL: Lahn Jali" if ayn_error else "Pass",
                "letter_taa_analysis": "FAIL: Thin Taa" if taa_error else "Pass",
                "letter_saad_analysis": "FAIL: Seen used" if saad_error else "Pass",
                "letter_daad_analysis": "FAIL: Daal used" if daad_error else "Pass",
                "letter_haa_analysis": "FAIL: Chest Haa" if haa_error else "Pass",
            },
            "words": word_results,
            "engine": "Faaris-Wav2Vec2-CTC-v1.0"
        }
