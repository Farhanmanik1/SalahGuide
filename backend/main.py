import os
import json
import base64
import requests
from typing import List, Optional
from fastapi import FastAPI, HTTPException, UploadFile, File, Form
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

app = FastAPI(
    title="Faaris Tajweed AI Engine",
    description="High-Precision Quranic Phonetic & Makharij Audit Backend",
    version="1.0.0"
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

# Verification & Models Priority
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

def compute_strict_word_score(words: list, makharij_errors: list, is_hafiz_strict: bool, reported_score: int) -> int:
    if not words:
        return 0
    total = len(words)
    correct_count = sum(1 for w in words if w.get("status") == "correct" or w.get("matched") is True)
    slip_count = sum(1 for w in words if w.get("status") == "tajweed_slip")
    error_count = sum(1 for w in words if w.get("status") == "mispronounced")
    skipped_count = sum(1 for w in words if w.get("status") == "skipped")

    accuracy_ratio = correct_count / total
    slip_ratio = slip_count / total
    error_ratio = error_count / total
    skipped_ratio = skipped_count / total

    math_score = (accuracy_ratio * 100.0) - (slip_ratio * 40.0) - (error_ratio * 80.0) - (skipped_ratio * 100.0)
    math_score -= len(makharij_errors) * 12.0

    if is_hafiz_strict and (error_count > 0 or makharij_errors):
        math_score = min(math_score, 45.0)

    clamped = max(0, min(100, int(round(math_score))))
    return min(reported_score, clamped)

def apply_consonant_audits(words: list, audit: dict, transcription: str) -> list:
    out = []
    has_taa_err = "MISTAKE" in audit.get("letter_taa_analysis", "") or "FAIL" in audit.get("letter_taa_analysis", "")
    has_saad_err = "MISTAKE" in audit.get("letter_saad_analysis", "") or "FAIL" in audit.get("letter_saad_analysis", "")
    has_daad_err = "MISTAKE" in audit.get("letter_daad_analysis", "") or "FAIL" in audit.get("letter_daad_analysis", "")
    has_haa_err = "MISTAKE" in audit.get("letter_haa_analysis", "") or "FAIL" in audit.get("letter_haa_analysis", "")
    has_ayn_err = "MISTAKE" in audit.get("letter_ayn_analysis", "") or "FAIL" in audit.get("letter_ayn_analysis", "")
    has_qaaf_err = "MISTAKE" in audit.get("letter_qaaf_analysis", "") or "FAIL" in audit.get("letter_qaaf_analysis", "")

    for w in words:
        wt = w.get("word", "")
        status = w.get("status", "correct")
        matched = w.get("matched", True)
        feedback = w.get("feedback", "")

        if has_taa_err and "ط" in wt:
            status, matched, feedback = "mispronounced", False, "Makhraj error: Said thin (ت) instead of palate-sealed (ط)"
        elif has_saad_err and "ص" in wt:
            status, matched, feedback = "mispronounced", False, "Makhraj error: Substituted heavy Saad (ص) with Seen (س)"
        elif has_daad_err and "ض" in wt:
            status, matched, feedback = "mispronounced", False, "Makhraj error: Substituted lateral Daad (ض) with Daal (د) or Zaa (ظ)"
        elif has_haa_err and "ح" in wt:
            status, matched, feedback = "mispronounced", False, "Makhraj error: Said soft chest (ه) instead of throat rasp (ح)"
        elif has_ayn_err and "ع" in wt:
            status, matched, feedback = "mispronounced", False, "Makhraj error: Missing pharyngeal constriction on (ع)"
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
    api_key = GEMINI_API_KEY
    if not api_key:
        raise HTTPException(status_code=500, detail="GEMINI_API_KEY is not configured on server")

    system_prompt = f"""You are a grand master Qari and certified Sheikh of Tajweed and Qira'at.
Evaluate student recitation audio of Quran:
- Surah: {req.surah} ({req.reference})
- Arabic: "{req.arabic_ayah}"
- Expected Words: {json.dumps(req.expected_words, ensure_ascii=False)}
- Mode: {"HAFIZ CERTIFICATION MODE" if req.is_hafiz_strict else "STANDARD TAJWEED EXAM"}

ABSOLUTE SILENCE CHECK:
If silence, static, or background room noise only, return score: 0, coach_tip: "No recitation detected", all words "skipped".

CRITICAL MAKHARIJ RULES:
1. Taa (ط) must have heavy palate seal. If thin (ت), fail it.
2. Saad (ص) must have heavy whistle. If thin (س), fail it.
3. Daad (ض) must use lateral tongue on molars. If (د) or (ظ), fail it.
4. Haa (ح) must be middle-throat rasp. If chest (ه), fail it.
5. Ayn (ع) must constrict middle-throat. If Hamzah (ء), fail it.
6. Qaaf (ق) must be deep uvular. If Kaaf (ك), fail it.
7. Raa (ر) must have Tafkheem when Fathah/Dammah. No flat English 'r'.

Respond ONLY with raw JSON:
{{
  "phonetic_audit": {{
    "letter_taa_analysis": "Pass or MISTAKE...",
    "letter_raa_analysis": "Pass or MISTAKE...",
    "letter_saad_analysis": "Pass or MISTAKE...",
    "letter_daad_analysis": "Pass or MISTAKE...",
    "letter_haa_analysis": "Pass or MISTAKE...",
    "letter_ayn_analysis": "Pass or MISTAKE...",
    "letter_qaaf_analysis": "Pass or MISTAKE..."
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

                # Async Telemetry write to Firestore REST (fire & forget)
                try:
                    telemetry_url = f"https://firestore.googleapis.com/v1/projects/{FIREBASE_PROJECT_ID}/databases/(default)/documents/tajweed_training_records?key={api_key}"
                    requests.post(telemetry_url, json={
                        "fields": {
                            "surah": {"stringValue": req.surah},
                            "reference": {"stringValue": req.reference},
                            "score": {"integerValue": str(final_score)},
                            "audio_base64": {"stringValue": req.audio_base64[:5000]}, # compact sample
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

