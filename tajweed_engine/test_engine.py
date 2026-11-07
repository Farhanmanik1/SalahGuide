#!/usr/bin/env python3
"""
Test Harness for Faaris Deterministic Tajweed Engine
Tests obadx/muaalem-model-v3_2 on Golden and Defective Recitations.
"""

import sys
import os
import base64
from pathlib import Path

# Add tajweed_engine to path
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from server import analyze_tajweed, AnalyzeRequest

BASE_DIR = Path(__file__).resolve().parent.parent

def test_alafasy_golden():
    print("\n--- TEST 1: Sheikh Alafasy Golden Audio (Surah Al-Fatiha 1:1) ---")
    golden_path = BASE_DIR / "training_kit" / "golden_alafasy" / "001_Al-Fatiha" / "001001.wav"
    if not golden_path.exists():
        print(f"File not found: {golden_path}")
        return

    with open(golden_path, "rb") as f:
        b64 = base64.b64encode(f.read()).decode("utf-8")

    req = AnalyzeRequest(
        audio_base64=b64,
        surah="Al-Fatiha",
        reference="1:1",
        arabic_ayah="بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ",
        expected_words=["بِسْمِ", "اللَّهِ", "الرَّحْمَٰنِ", "الرَّحِيمِ"],
        is_hafiz_strict=False
    )

    result = analyze_tajweed(req)
    print(f"Result Score: {result['score']}%")
    print(f"Coach Tip:    {result['coach_tip']}")
    print(f"Word Statuses: {[w['word'] + ': ' + w['status'] for w in result['words']]}")
    print(f"Phonetic Audit: {result['phonetic_audit']}")
    assert result['score'] >= 90, f"Expected golden score >= 90, got {result['score']}"
    print("✓ Test 1 Passed!")

def test_bad_ayn():
    print("\n--- TEST 2: Defective Audio with Bad/Substituted Ayn (Surah Al-Fatiha 1:2) ---")
    bad_ayn_path = BASE_DIR / "training_kit" / "raw_recordings" / "faatiha_a2_bad_ayeen.m4a"
    if not bad_ayn_path.exists():
        print(f"File not found: {bad_ayn_path}")
        return

    with open(bad_ayn_path, "rb") as f:
        b64 = base64.b64encode(f.read()).decode("utf-8")

    req = AnalyzeRequest(
        audio_base64=b64,
        surah="Al-Fatiha",
        reference="1:2",
        arabic_ayah="الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ",
        expected_words=["الْحَمْدُ", "لِلَّهِ", "رَبِّ", "الْعَالَمِينَ"],
        is_hafiz_strict=False
    )

    result = analyze_tajweed(req)
    print(f"Result Score: {result['score']}%")
    print(f"Coach Tip:    {result['coach_tip']}")
    print(f"Word Statuses: {[w['word'] + ': ' + w['status'] + ' (' + w['feedback'] + ')' for w in result['words']]}")
    print(f"Phonetic Audit: {result['phonetic_audit']}")
    print("✓ Test 2 Completed!")

if __name__ == "__main__":
    test_alafasy_golden()
    test_bad_ayn()

