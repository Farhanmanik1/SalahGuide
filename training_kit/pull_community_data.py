#!/usr/bin/env python3
"""
SalahGuide Community Data Synchronizer
Pulls real-world recitation telemetry from Firestore and compiles it into the training dataset.
"""

import os
import json
import base64
import urllib.request
import subprocess

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
COMMUNITY_DIR = os.path.join(BASE_DIR, "raw_recordings", "community")
PROJECT_ID = "salahguide-d2c18"

os.makedirs(COMMUNITY_DIR, exist_ok=True)

def fetch_firestore_records(api_key=None):
    print("Connecting to Firestore collection: tajweed_training_records...")
    url = f"https://firestore.googleapis.com/v1/projects/{PROJECT_ID}/databases/(default)/documents/tajweed_training_records"
    if api_key:
        url += f"?key={api_key}"

    try:
        req = urllib.request.Request(url, headers={"User-Agent": "SalahGuide-Trainer/1.0"})
        with urllib.request.urlopen(req) as resp:
            data = json.loads(resp.read().decode("utf-8"))
            docs = data.get("documents", [])
            print(f"✓ Found {len(docs)} community recitation samples.")
            return docs
    except Exception as e:
        print(f"Note: Could not query Firestore directly via public REST: {e}")
        print("Ensure Firestore read rules allow reading training records, or pass a valid API key.")
        return []

def process_records(docs):
    count = 0
    for doc in docs:
        fields = doc.get("fields", {})
        audio_b64 = fields.get("audio_base64", {}).get("stringValue")
        surah = fields.get("surah", {}).get("stringValue", "faatiha").lower().replace(" ", "").replace("-", "")
        ref = fields.get("reference", {}).get("stringValue", "1")
        score = fields.get("score", {}).get("integerValue", "50")

        if not audio_b64:
            continue

        doc_name = os.path.basename(doc.get("name", "sample"))
        tag = "good" if int(score) >= 80 else "defect"
        out_filename = f"{surah}_a{ref}_{tag}_{doc_name[:8]}.m4a"
        out_path = os.path.join(COMMUNITY_DIR, out_filename)

        try:
            audio_bytes = base64.b64decode(audio_b64)
            with open(out_path, "wb") as f:
                f.write(audio_bytes)
            count += 1
        except Exception as e:
            print(f"Error decoding sample {doc_name}: {e}")

    print(f"✓ Extracted {count} community audio files to {COMMUNITY_DIR}")

def main():
    print("==================================================")
    print("   SALAHGUIDE COMMUNITY DATA FLYWHEEL            ")
    print("==================================================")
    docs = fetch_firestore_records()
    if docs:
        process_records(docs)
        print("\nRebuilding dataset with new community samples...")
        subprocess.run(["python3", os.path.join(BASE_DIR, "build_dataset.py")])
    else:
        print("\nNo remote samples to pull yet. As users recite in the app, records will appear in Firestore.")

if __name__ == "__main__":
    main()

