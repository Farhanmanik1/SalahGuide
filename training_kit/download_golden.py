import os
import urllib.request
import subprocess

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
GOLDEN_DIR = os.path.join(BASE_DIR, "golden_alafasy")
os.makedirs(GOLDEN_DIR, exist_ok=True)

# Surah Al-Fatiha (1:1 to 1:7)
# Surah Al-Ikhlas (112:1 to 112:4)
# Surah Al-Falaq (113:1 to 113:5)
# Surah An-Nas (114:1 to 114:6)
SURAHS = [
    (1, 7, "Al-Fatiha"),
    (112, 4, "Al-Ikhlas"),
    (113, 5, "Al-Falaq"),
    (114, 6, "An-Nas"),
]

print("=== Downloading Master Qari (Sheikh Alafasy) Golden Dataset ===")
for surah_num, total_ayahs, surah_name in SURAHS:
    print(f"\nDownloading Surah {surah_name} (Chapter {surah_num})...")
    surah_folder = os.path.join(GOLDEN_DIR, f"{surah_num:03d}_{surah_name}")
    os.makedirs(surah_folder, exist_ok=True)

    for ayah in range(1, total_ayahs + 1):
        file_id = f"{surah_num:03d}{ayah:03d}"
        mp3_url = f"https://everyayah.com/data/Alafasy_128kbps/{file_id}.mp3"
        mp3_path = os.path.join(surah_folder, f"{file_id}.mp3")
        wav_path = os.path.join(surah_folder, f"{file_id}.wav")

        if not os.path.exists(wav_path):
            try:
                urllib.request.urlretrieve(mp3_url, mp3_path)
                # Convert to standard 16kHz mono WAV using ffmpeg
                subprocess.run(
                    ["ffmpeg", "-y", "-i", mp3_path, "-ar", "16000", "-ac", "1", wav_path],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    check=True,
                )
                if os.path.exists(mp3_path):
                    os.remove(mp3_path)
                print(f"  ✓ Ayah {ayah} -> {file_id}.wav (16kHz mono)")
            except Exception as e:
                print(f"  ✗ Failed Ayah {ayah}: {e}")
        else:
            print(f"  • Ayah {ayah} already exists")

print("\nGolden Dataset downloaded and converted to 16kHz WAV successfully!")

