import base64
import json
import urllib.request
import os

key = "AQ.Ab8RN6Ld6nAnw4DAPIajR6FeMmhNbCgjoFLbzlb8TvwNMvbCrQ"

audio_path = os.path.join(os.path.dirname(__file__), "..", "raw_recordings", "faatiha_a2_bad_ayeen.m4a")
with open(audio_path, "rb") as f:
    b64 = base64.b64encode(f.read()).decode("utf-8")

prompt = """You are a grand master Qari and certified Sheikh of Tajweed and Qira'at.
Evaluate student recitation audio of Quran:
- Surah: Al-Fatiha (1:2)
- Arabic: "الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ"
- Expected Words: ["الْحَمْدُ", "لِلَّهِ", "رَبِّ", "الْعَالَمِينَ"]

CRITICAL MAKHARIJ RULES:
1. Ayn (ع): Deep constriction of the epiglottis in the middle of the throat (وسط الحلق). If the reciter articulates a plain English vowel, flat Alif, or glottal stop / Hamzah (ء) ("Al-Alameen" instead of deep pharyngeal "Al-'Alameen"):
   - This is a FATAL LAHN JALI (Major Mistake).
   - "letter_ayn_analysis": MUST be "FAIL: Substituted Ayn (ع) with Hamzah or flat vowel"
   - For "الْعَالَمِينَ", set status: "mispronounced", matched: false, feedback: "Makhraj error: Missing pharyngeal constriction on (ع)".
   - Deduct at least 25 points.

Respond ONLY with raw JSON:
{
  "phonetic_audit": {
    "letter_ayn_analysis": "<Explicit acoustic finding for Ayn (ع): either 'Pass' or 'FAIL: ...'>",
    "letter_haa_analysis": "<finding>",
    "letter_raa_analysis": "<finding>"
  },
  "score": <0-100 integer>,
  "transcription": "<exact Arabic words heard>",
  "words": [
    {"word": "<word>", "matched": true/false, "status": "correct|tajweed_slip|mispronounced|skipped", "feedback": "<feedback>"}
  ],
  "coach_tip": "<coaching>"
}"""

body = {
    "contents": [
        {
            "role": "user",
            "parts": [
                {"text": prompt},
                {"inline_data": {"mime_type": "audio/wav", "data": b64}}
            ]
        }
    ],
    "generationConfig": {
        "temperature": 0.0,
        "maxOutputTokens": 2048,
        "responseMimeType": "application/json"
    }
}

req = urllib.request.Request(
    f"https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent?key={key}",
    data=json.dumps(body).encode("utf-8"),
    headers={"Content-Type": "application/json"}
)

try:
    with urllib.request.urlopen(req) as resp:
        data = json.loads(resp.read().decode())
        print(data["candidates"][0]["content"]["parts"][0]["text"])
except Exception as e:
    print("Error:", e)

