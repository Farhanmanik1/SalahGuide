#!/usr/bin/env python3
"""
Faaris Tajweed AI Engine - Microservice Server
Powered by obadx/muaalem-model-v3_2 via quran-muaalem & quran-transcript
100% Deterministic Acoustic Multi-Level CTC evaluation.
"""

import os
import io
import re
import base64
import tempfile
import subprocess
from dataclasses import asdict
from typing import List, Optional

from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

import torch
import librosa
from quran_transcript import Aya, quran_phonetizer, MoshafAttributes
from quran_muaalem import Muaalem

from tajweed_diff import diff_and_classify_recitation

app = FastAPI(
    title="Faaris Deterministic Tajweed Engine",
    description="Multi-Level CTC Quranic Phonetics & Sifat Evaluation Service",
    version="2.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 1. Device Selection (CUDA -> MPS for Apple Silicon -> CPU)
if torch.cuda.is_available():
    DEVICE = "cuda"
    DTYPE = torch.bfloat16
elif torch.backends.mps.is_available():
    DEVICE = "mps"
    DTYPE = torch.float32
else:
    DEVICE = "cpu"
    DTYPE = torch.float32

print(f"[TajweedEngine] Initializing Muaalem AI model on device: {DEVICE} (dtype: {DTYPE})...")

# 2. Model Initialization
MODEL_NAME = "obadx/muaalem-model-v3_2"
muaalem_model = Muaalem(
    model_name_or_path=MODEL_NAME,
    device=DEVICE,
    dtype=DTYPE
)

# 3. Standard Hafs 'an 'Asim Tajweed Rules Configuration
moshaf_attrs = MoshafAttributes(
    rewaya="hafs",
    madd_monfasel_len=4,
    madd_mottasel_len=4,
    madd_mottasel_waqf=4,
    madd_aared_len=4,
)

print("[TajweedEngine] Muaalem Model & Hafs Rules loaded successfully!")

class AnalyzeRequest(BaseModel):
    audio_base64: str
    surah: str
    reference: str
    arabic_ayah: str
    expected_words: List[str]
    is_hafiz_strict: bool = False
    api_key: Optional[str] = None

def parse_surah_ayah(reference: str, surah_name: str) -> tuple[int, int]:
    """Parse '1:2' into (1, 2)"""
    match = re.search(r'(\d+)\s*[:\.]\s*(\d+)', reference)
    if match:
        return int(match.group(1)), int(match.group(2))
    
    # Fallback search digits
    digits = re.findall(r'\d+', reference)
    if len(digits) >= 2:
        return int(digits[0]), int(digits[1])
    elif len(digits) == 1:
        return 1, int(digits[0])
    return 1, 1

def decode_audio_to_16k_mono(audio_base64: str) -> librosa.NDArray:
    """Decodes base64 audio and resamples to strictly 16,000 Hz mono."""
    audio_bytes = base64.b64decode(audio_base64)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as in_file:
        in_file.write(audio_bytes)
        in_path = in_file.name

    out_path = in_path + "_16k.wav"
    try:
        # Use ffmpeg to normalize format to standard PCM 16kHz mono
        subprocess.run(
            ["ffmpeg", "-y", "-i", in_path, "-ar", "16000", "-ac", "1", out_path],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=True
        )
        wav, _ = librosa.load(out_path, sr=16000, mono=True)
        return wav
    finally:
        if os.path.exists(in_path):
            os.remove(in_path)
        if os.path.exists(out_path):
            os.remove(out_path)

@app.get("/")
@app.get("/health")
def health():
    return {
        "status": "healthy",
        "service": "Faaris Deterministic Tajweed Engine",
        "model": MODEL_NAME,
        "device": DEVICE,
        "engine": "quran-muaalem (Multi-Level CTC)"
    }

@app.post("/api/v1/analyze-tajweed")
@app.post("/v1/analyze-tajweed")
@app.post("/analyze-tajweed")
def analyze_tajweed(req: AnalyzeRequest):
    try:
        surah_num, ayah_num = parse_surah_ayah(req.reference, req.surah)
        print(f"[TajweedEngine] Evaluating Surah {surah_num}, Ayah {ayah_num} ({req.reference})...")

        # 1. Decode & Load Audio at 16,000 Hz Mono
        wave = decode_audio_to_16k_mono(req.audio_base64)
        if len(wave) < 8000: # less than 0.5 sec
            return {
                "score": 0,
                "transcription": "",
                "coach_tip": "Audio recording too short or silent. Please recite clearly.",
                "words": [
                    {"word": w, "status": "skipped", "matched": False, "feedback": "No recitation detected"}
                    for w in req.expected_words
                ],
                "phonetic_audit": {"status": "silent"}
            }

        # 2. Generate Ground Truth (Uthmani Text, Expected Phonemes & 10 Sifat)
        try:
            aya_obj = Aya(surah_num, ayah_num)
            uthmani_text = aya_obj.get().uthmani
        except Exception:
            uthmani_text = req.arabic_ayah

        phonetizer_out = quran_phonetizer(uthmani_text, moshaf_attrs, remove_spaces=True)

        # 3. Multi-Level CTC Inference
        outs = muaalem_model(
            [wave],
            [phonetizer_out],
            sampling_rate=16000
        )

        predicted_phonemes = outs[0].phonemes.text
        predicted_sifat = [asdict(s) for s in outs[0].sifat]
        expected_phonemes = phonetizer_out.phonemes
        expected_sifat = [asdict(s) for s in phonetizer_out.sifat]

        # 4. Deterministic Sequence Alignment & Word Mapping
        expected_words = req.expected_words if req.expected_words else req.arabic_ayah.split()
        evaluation_result = diff_and_classify_recitation(
            expected_phonemes=expected_phonemes,
            predicted_phonemes=predicted_phonemes,
            expected_sifat=expected_sifat,
            predicted_sifat=predicted_sifat,
            expected_words=expected_words
        )

        print(f"[TajweedEngine] Evaluation complete! Deterministic Score: {evaluation_result['score']}%")
        return evaluation_result

    except Exception as e:
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=f"Acoustic evaluation error: {str(e)}")

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("server:app", host="0.0.0.0", port=8000, reload=False)

