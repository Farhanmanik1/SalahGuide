import os
import csv
import json
import random
import urllib.request
import subprocess
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
DATASET_DIR = BASE_DIR / "dataset"
AUDIO_DIR = DATASET_DIR / "audio"
DATASET_DIR.mkdir(parents=True, exist_ok=True)
AUDIO_DIR.mkdir(parents=True, exist_ok=True)

# Top reciters on EveryAyah for rich acoustic variety
RECITERS = [
    ("Alafasy_128kbps", "alafasy"),
    ("Husary_128kbps", "husary"),
    ("Minshawy_Murattal_128kbps", "minshawy"),
]

# Short surahs commonly memorized and tested (Surah 1, 105 to 114)
SURAHS = [
    (1, 7, "Al-Fatiha"),
    (105, 5, "Al-Fil"),
    (106, 4, "Quraysh"),
    (107, 7, "Al-Ma'un"),
    (108, 3, "Al-Kawthar"),
    (109, 6, "Al-Kafirun"),
    (110, 3, "An-Nasr"),
    (111, 5, "Al-Masad"),
    (112, 4, "Al-Ikhlas"),
    (113, 5, "Al-Falaq"),
    (114, 6, "An-Nas"),
]

# Standard Uthmani / Arabic verse texts with diacritics
VERSES_TEXT = {
    # Surah 1: Al-Fatiha
    "001001": "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ",
    "001002": "الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ",
    "001003": "الرَّحْمَٰنِ الرَّحِيمِ",
    "001004": "مَالِكِ يَوْمِ الدِّينِ",
    "001005": "إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ",
    "001006": "اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ",
    "001007": "صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ",
    # Surah 112: Al-Ikhlas
    "112001": "قُلْ هُوَ اللَّهُ أَحَدٌ",
    "112002": "اللَّهُ الصَّمَدُ",
    "112003": "لَمْ يَلِدْ وَلَمْ يُولَدْ",
    "112004": "وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ",
    # Surah 113: Al-Falaq
    "113001": "قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ",
    "113002": "مِن شَرِّ مَا خَلَقَ",
    "113003": "وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ",
    "113004": "وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ",
    "113005": "وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ",
    # Surah 114: An-Nas
    "114001": "قُلْ أَعُوذُ بِرَبِّ النَّاسِ",
    "114002": "مَلِكِ النَّاسِ",
    "114003": "إِلَٰهِ النَّاسِ",
    "114004": "مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ",
    "114005": "الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ",
    "114006": "مِنَ الْجِنَّةِ وَالنَّاسِ",
}

def normalize_text_for_acoustic_model(text: str) -> str:
    """Normalize Arabic text to canonical phoneme character set."""
    # Remove Quranic recitation stop signs and ornaments
    text = "".join(c for c in text if c not in "ۖۗۚۛۜ۝۞ۣ۟۠ۡۢۤۥۦ")
    # Retain core consonants and basic short vowels (Fathah, Dammah, Kasrah, Sukun, Shaddah)
    return " ".join(text.split()).strip()

def download_and_convert(mp3_url: str, target_wav: Path) -> bool:
    if target_wav.exists() and target_wav.stat().st_size > 1000:
        return True
    temp_mp3 = target_wav.with_suffix(".mp3")
    try:
        urllib.request.urlretrieve(mp3_url, temp_mp3)
        # Resample to 16kHz mono WAV (standard for Wav2Vec2 / Whisper)
        subprocess.run(
            ["ffmpeg", "-y", "-i", str(temp_mp3), "-ar", "16000", "-ac", "1", str(target_wav)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=True
        )
        if temp_mp3.exists():
            temp_mp3.unlink()
        return True
    except Exception as e:
        if temp_mp3.exists():
            temp_mp3.unlink()
        print(f"Warning: Could not process {mp3_url}: {e}")
        return False

def build_dataset():
    print("==================================================")
    print(" Building Tajweed Acoustic Model Training Dataset ")
    print("==================================================")
    rows = []

    for reciter_folder, reciter_code in RECITERS:
        print(f"\nProcessing Reciter: {reciter_code} ({reciter_folder})...")
        for surah_num, total_ayahs, surah_name in SURAHS:
            for ayah in range(1, total_ayahs + 1):
                file_id = f"{surah_num:03d}{ayah:03d}"
                text = VERSES_TEXT.get(file_id)
                if not text:
                    continue

                mp3_url = f"https://everyayah.com/data/{reciter_folder}/{file_id}.mp3"
                target_wav = AUDIO_DIR / f"{reciter_code}_{file_id}.wav"

                success = download_and_convert(mp3_url, target_wav)
                if success:
                    clean_text = normalize_text_for_acoustic_model(text)
                    rows.append({
                        "audio_path": str(target_wav.relative_to(DATASET_DIR)),
                        "text": clean_text,
                        "surah": surah_name,
                        "reference": f"{surah_num}:{ayah}",
                        "is_correct": 1,
                        "reciter": reciter_code
                    })

    # Pull local custom/community recordings if present
    raw_rec_dir = BASE_DIR / "raw_recordings"
    if raw_rec_dir.exists():
        for wav_file in raw_rec_dir.glob("*.wav"):
            rows.append({
                "audio_path": str(wav_file.relative_to(DATASET_DIR) if wav_file.is_relative_to(DATASET_DIR) else wav_file),
                "text": "الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ", # default baseline
                "surah": "Community Sample",
                "reference": "custom",
                "is_correct": 1,
                "reciter": "community"
            })

    random.seed(42)
    random.shuffle(rows)

    split_idx = int(len(rows) * 0.85)
    train_rows = rows[:split_idx]
    val_rows = rows[split_idx:]

    print(f"\nTotal Dataset Samples: {len(rows)}")
    print(f"  • Training Samples:   {len(train_rows)}")
    print(f"  • Validation Samples: {len(val_rows)}")

    fieldnames = ["audio_path", "text", "surah", "reference", "is_correct", "reciter"]
    
    with open(DATASET_DIR / "train.csv", "w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(train_rows)

    with open(DATASET_DIR / "val.csv", "w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(val_rows)

    vocab = sorted(list(set("".join([r["text"] for r in rows]))))
    vocab_dict = {char: idx for idx, char in enumerate(vocab)}
    vocab_dict["<pad>"] = len(vocab_dict)
    vocab_dict["<s>"] = len(vocab_dict)
    vocab_dict["</s>"] = len(vocab_dict)
    vocab_dict["<unk>"] = len(vocab_dict)

    with open(DATASET_DIR / "vocab.json", "w", encoding="utf-8") as f:
        json.dump(vocab_dict, f, ensure_ascii=False, indent=2)

    print(f"\n✓ Generated {DATASET_DIR / 'train.csv'}")
    print(f"✓ Generated {DATASET_DIR / 'val.csv'}")
    print(f"✓ Generated {DATASET_DIR / 'vocab.json'} ({len(vocab_dict)} phoneme tokens)")
    print("\nDataset preparation completed successfully!")

if __name__ == "__main__":
    build_dataset()
