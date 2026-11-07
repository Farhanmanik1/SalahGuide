import os
import json
import base64
import requests
from typing import List, Optional
from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

try:
    from .acoustic_engine import acoustic_engine
except ImportError:
    try:
        from acoustic_engine import acoustic_engine
    except ImportError:
        acoustic_engine = None

app = FastAPI(
    title="Faaris Tajweed AI Engine",
    description="High-Precision Quranic Phonetic & Makharij Audit Backend",
    version="1.0.0",
    docs_url="/docs",
    openapi_url="/openapi.json"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

GEMINI_API_KEY = os.getenv("GEMINI_API_KEY", "")
FIREBASE_PROJECT_ID = os.getenv("FIREBASE_PROJECT_ID", "salahguide-d2c18")

FALLBACK_MODELS = [
    "gemini-3.5-flash",
    "gemini-3.1-flash-lite",
    "gemini-3.6-flash",
    "gemini-flash-lite-latest",
]

class AnalyzeRequest(BaseModel):
    audio_base64: str
    surah: str
    reference: str
    arabic_ayah: str
    expected_words: List[str]
    is_hafiz_strict: bool = False
    api_key: Optional[str] = None

def compute_strict_word_score(words: list, makharij_errors: list, is_hafiz_strict: bool, reported_score: int) -> int:
    if not words:
        return 0
    total = len(words)
    correct_count = sum(1 for w in words if w.get("status") == "correct" and w.get("matched") is True)
    slip_count = sum(1 for w in words if w.get("status") == "tajweed_slip")
    error_count = sum(1 for w in words if w.get("status") == "mispronounced")
    skipped_count = sum(1 for w in words if w.get("status") == "skipped")

    accuracy_ratio = correct_count / total
    slip_ratio = slip_count / total
    error_ratio = error_count / total
    skipped_ratio = skipped_count / total

    if correct_count == 0:
        return 0

    math_score = (accuracy_ratio * 100.0) - (slip_ratio * 40.0) - (error_ratio * 80.0) - (skipped_ratio * 100.0)
    math_score -= len(makharij_errors) * 15.0

    # Lahn Jali (Major Makhraj Error on critical letters like Ayn, Taa, Daad, Saad, Haa)
    # CANNOT receive a passing grade. Hard cap at 40!
    if error_count > 0 or makharij_errors:
        math_score = min(math_score, 40.0)

    if error_count >= 2:
        math_score = min(math_score, 20.0)

    if is_hafiz_strict and (error_count > 0 or makharij_errors):
        math_score = min(math_score, 25.0)

    clamped = max(0, min(100, int(round(math_score))))
    return min(reported_score, clamped)

def apply_consonant_audits(words: list, audit: dict, transcription: str) -> list:
    out = []

    def check_error(key: str, extra_keywords: list = None) -> bool:
        val = audit.get(key, "").lower()
        if not val or val.startswith("pass") or val.startswith("accurate") or "not in verse" in val:
            return False
        fail_keys = ["fail", "mistake", "error", "substitut", "wrong", "missing", "flat", "weak", "soft"]
        if extra_keywords:
            fail_keys.extend(extra_keywords)
        return any(k in val for k in fail_keys)

    has_taa_err = check_error("letter_taa_analysis", ["thin", "ت"])
    has_saad_err = check_error("letter_saad_analysis", ["seen", "س"])
    has_daad_err = check_error("letter_daad_analysis", ["daal", "د", "zaa", "ظ", "ز"])
    has_haa_err = check_error("letter_haa_analysis", ["chest", "ه"])
    has_qaaf_err = check_error("letter_qaaf_analysis", ["kaaf", "ك"])

    # Ultra-Sensitive Ayn (ع) Detection
    has_ayn_err = check_error("letter_ayn_analysis", ["hamzah", "alif", "glottal", "swallow", "drop", "ء", "آ", "أ", "إ"])
    all_words_text = "".join([w.get("word", "") for w in words])
    if "ع" in all_words_text:
        # If transcription replaced Ayn with Hamzah (e.g. الآلمين, الألمين, نئبد, أنئمت)
        if any(k in transcription for k in ["الآلمين", "الءالمين", "الألمين", "نئبد", "نءبد", "أنئمت", "أنءمت", "نابود"]):
            has_ayn_err = True
        # Or if any word's original feedback flagged Ayn
        for w in words:
            fb = w.get("feedback", "").lower()
            if "ع" in w.get("word", "") and any(k in fb for k in ["ayn", "hamzah", "makhraj", "throat", "constrict", "flat"]):
                has_ayn_err = True
                break

    for w in words:
        wt = w.get("word", "")
        status = w.get("status", "correct")
        matched = w.get("matched", True)
        feedback = w.get("feedback", "")

        if has_ayn_err and "ع" in wt:
            status, matched, feedback = "mispronounced", False, "Fatal Makhraj error: Substituted throat constriction (ع) with Hamzah/flat vowel (ء). Squeeze middle of throat."
        elif has_taa_err and "ط" in wt:
            status, matched, feedback = "mispronounced", False, "Makhraj error: Said thin (ت) instead of palate-sealed (ط)"
        elif has_saad_err and "ص" in wt:
            status, matched, feedback = "mispronounced", False, "Makhraj error: Substituted heavy Saad (ص) with Seen (س)"
        elif has_daad_err and "ض" in wt:
            status, matched, feedback = "mispronounced", False, "Makhraj error: Substituted lateral Daad (ض) with Daal (د) or Zaa (ظ)"
        elif has_haa_err and "ح" in wt:
            status, matched, feedback = "mispronounced", False, "Makhraj error: Said soft chest (ه) instead of throat rasp (ح)"
        elif has_qaaf_err and "ق" in wt:
            status, matched, feedback = "mispronounced", False, "Makhraj error: Pronounced deep Qaaf (ق) as front Kaaf (ك)"

        out.append({
            "word": wt,
            "status": status,
            "matched": matched and (status == "correct"),
            "feedback": feedback
        })
    return out

@app.get("/")
@app.get("/api")
@app.get("/health")
@app.get("/api/health")
def health():
    return {
        "status": "healthy",
        "service": "Faaris Tajweed AI Engine",
        "cloud": "Vercel Global Edge",
        "uptime": "24/7 Always Online"
    }

@app.post("/api/v1/analyze-tajweed")
@app.post("/v1/analyze-tajweed")
@app.post("/analyze-tajweed")
@app.post("/api/analyze-tajweed")
def analyze_tajweed(req: AnalyzeRequest):
    # 1. Custom Fine-Tuned Acoustic Model (Zero-Hallucination CTC Engine)
    if acoustic_engine and acoustic_engine.is_ready:
        custom_result = acoustic_engine.evaluate(
            audio_base64=req.audio_base64,
            expected_verse=req.arabic_ayah,
            expected_words=req.expected_words,
            is_hafiz_strict=req.is_hafiz_strict
        )
        if custom_result:
            return custom_result

    api_key = req.api_key or GEMINI_API_KEY
    if not api_key:
        raise HTTPException(status_code=500, detail="GEMINI_API_KEY is not configured on server or request")

    system_prompt = f"""You are a world-class grand master Sheikh of Tajweed and Qira'at (Muqri').
Evaluate the student's audio recitation with extreme phonetic rigor:
- Target Verse: {req.surah} ({req.reference})
- Arabic: "{req.arabic_ayah}"
- Expected Words: {json.dumps(req.expected_words, ensure_ascii=False)}
- Mode: {"HAFIZ CERTIFICATION MODE" if req.is_hafiz_strict else "STANDARD TAJWEED EXAM"}

ABSOLUTE CARDINAL RULE 0: ZERO AUTO-CORRECTION (RAW PHONETIC TRANSCRIPTION ONLY)
- DO NOT AUTO-CORRECT the student's speech to match the expected Holy Quranic text!
- Audio models frequently hallucinate canonical text when hearing flawed, mispronounced, or completely wrong words.
- YOU ARE STRICTLY FORBIDDEN FROM AUTO-CORRECTING.
- Transcribe EXACTLY what the student articulated phonetically into the "transcription" field.
- If the student spoke completely wrong words, gibberish, or substituted letters (e.g. saying Hamzah/Alif instead of Ayn, or light 't' instead of Taa 'ط'), TRANSCRIBE THE ACTUAL SOUNDS HEARD.
- If the recitation does not match the target verse or is recited incorrectly:
  * For every incorrect or mangled word, set "status": "mispronounced", "matched": false.
  * If the student recited every single word wrong or recited wrong words, the score MUST be between 0 and 15. NEVER award a passing grade.

ABSOLUTE SILENCE CHECK:
If silence, static, or background room noise only, return score: 0, coach_tip: "No recitation detected", all words "skipped".

CRITICAL CARDINAL LAW ON LETTER AYN (ع):
- 'ع' (Ayn) is articulated strictly by DEEP PHARYNGEAL CONSTRICTION in the MIDDLE OF THE THROAT (وسط الحلق).
- It MUST produce a deep, gripped, choked friction sound.
- FATAL ERROR (LAHN JALI): If the reciter articulates a flat vowel, ordinary English 'a', Alif, or glottal stop / Hamzah (ء) without deep middle-throat constriction (e.g. saying "Al-Alameen" or "Na-budu" or "An-amta"):
  -> THIS IS A FATAL MEANING-ALTERING ERROR.
  -> You MUST set "letter_ayn_analysis": "FAIL: Substituted Ayn (ع) with Hamzah (ء) or flat English vowel"
  -> For any word containing 'ع' (e.g. "الْعَالَمِينَ", "نَعْبُدُ", "نَسْتَعِينُ", "أَنْعَمْتَ", "عَلَيْهِمْ"), YOU MUST set:
     "status": "mispronounced", "matched": false
  -> Set "feedback": "Fatal Lahn Jali: Squeeze the middle of your throat (وسط الحلق) for (ع). Do NOT say flat vowel or Hamzah (ء)."
  -> Deduct at least 35 points! Maximum score is 40.

CRITICAL MAKHARIJ RULES:
1. Taa (ط): Heavy palate roof seal (Isti'laa & Itbaaq). If thin (ت), set "status": "mispronounced", matched: false.
2. Saad (ص): Full-mouthed whistling letter. If light Seen (س), set "status": "mispronounced", matched: false.
3. Daad (ض): Lateral tongue against upper molars with Istitaalah. If front Daal (د) or buzzing (ظ/ز), set "status": "mispronounced", matched: false.
4. Haa (ح): Rasp from middle-throat. If soft chest sigh (ه), set "status": "mispronounced", matched: false.
5. Qaaf (ق): Deep uvular strike. If front Kaaf (ك), set "status": "mispronounced", matched: false.
6. Raa (ر): Thick Tafkheem on Fathah/Dammah. If flat English 'r', set "status": "tajweed_slip", matched: false.

NEGATIVE EXEMPLAR:
If the reciter said "Al-Alameen" with flat vowel or Hamzah on Ayn:
"phonetic_audit": {{"letter_ayn_analysis": "FAIL: Substituted middle-throat (ع) with flat vowel / Hamzah (ء)"}},
"score": 35,
"transcription": "الْحَمْدُ لِلَّهِ رَبِّ الْآلَمِينَ",
"words": [{{"word": "الْعَالَمِينَ", "status": "mispronounced", "matched": false, "feedback": "Fatal Makhraj error on Ayn (ع)"}}],
"coach_tip": "Focus on squeezing your throat for the letter Ayn (ع)."

Respond ONLY with raw JSON:
{{
  "phonetic_audit": {{
    "letter_ayn_analysis": "<'Pass' or 'FAIL: ...'>",
    "letter_taa_analysis": "<'Pass' or 'FAIL: ...'>",
    "letter_saad_analysis": "<'Pass' or 'FAIL: ...'>",
    "letter_daad_analysis": "<'Pass' or 'FAIL: ...'>",
    "letter_haa_analysis": "<'Pass' or 'FAIL: ...'>",
    "letter_qaaf_analysis": "<'Pass' or 'FAIL: ...'>",
    "letter_raa_analysis": "<'Pass' or 'FAIL: ...'>"
  }},
  "score": <0-100 integer>,
  "transcription": "<exact Arabic words heard>",
  "words": [
    {{"word": "<word>", "matched": true/false, "status": "correct|tajweed_slip|mispronounced|skipped", "feedback": "<feedback>"}}
  ],
  "coach_tip": "<1-2 sentence coaching advice>"
}}"""

    body = {
        "contents": [
            {
                "role": "user",
                "parts": [
                    {"text": system_prompt},
                    {"inline_data": {"mime_type": "audio/wav", "data": req.audio_base64}}
                ]
            }
        ],
        "generationConfig": {
            "temperature": 0.0,
            "maxOutputTokens": 2048,
            "responseMimeType": "application/json"
        }
    }

    last_error = None
    for model in FALLBACK_MODELS:
        try:
            url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={api_key}"
            res = requests.post(url, json=body, timeout=40)
            if res.status_code == 200:
                data = res.json()
                raw_text = data["candidates"][0]["content"]["parts"][0]["text"]
                parsed = json.loads(raw_text)

                audit = parsed.get("phonetic_audit", {})
                words = parsed.get("words", [])
                score = parsed.get("score", 50)
                transcription = parsed.get("transcription", "")
                tip = parsed.get("coach_tip", "")

                audited_words = apply_consonant_audits(words, audit, transcription)
                final_score = compute_strict_word_score(audited_words, [], req.is_hafiz_strict, score)

                # Async Telemetry write to Firestore REST
                try:
                    telemetry_url = f"https://firestore.googleapis.com/v1/projects/{FIREBASE_PROJECT_ID}/databases/(default)/documents/tajweed_training_records?key={api_key}"
                    requests.post(telemetry_url, json={
                        "fields": {
                            "surah": {"stringValue": req.surah},
                            "reference": {"stringValue": req.reference},
                            "score": {"integerValue": str(final_score)},
                            "audio_base64": {"stringValue": req.audio_base64[:5000]},
                            "transcription": {"stringValue": transcription}
                        }
                    }, timeout=2)
                except Exception:
                    pass

                return {
                    "score": final_score,
                    "words": audited_words,
                    "phonetic_audit": audit,
                    "transcription": transcription,
                    "coach_tip": tip,
                    "model_used": model
                }
        except Exception as e:
            last_error = str(e)
            continue

    raise HTTPException(status_code=502, detail=f"All AI models exhausted: {last_error}")

@app.api_route("/{path_name:path}", methods=["GET", "POST"])
def catch_all(path_name: str):
    return {
        "status": "healthy",
        "service": "Faaris Tajweed AI Engine",
        "cloud": "Vercel Global Edge",
        "uptime": "24/7 Always Online",
        "path_received": path_name
    }
