import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

final quranAudioRepositoryProvider = Provider((ref) => QuranAudioRepository());

class QuranAudioRepository {
  final Dio _dio = Dio();

  /// Gets the local directory where audio will be stored.
  Future<Directory> _getAudioDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    final audioDir = Directory(p.join(docs.path, 'quran_audio'));
    if (!await audioDir.exists()) {
      await audioDir.create(recursive: true);
    }
    return audioDir;
  }

  /// Gets the expected local file path for a specific Surah and Ayah.
  Future<File> getLocalAudioFile(int surahNumber, int ayahNumber) async {
    final dir = await _getAudioDirectory();
    final surahStr = surahNumber.toString().padLeft(3, '0');
    final ayahStr = ayahNumber.toString().padLeft(3, '0');
    final fileName = '${surahStr}${ayahStr}.mp3';
    return File(p.join(dir.path, fileName));
  }

  /// Downloads the audio for a specific Ayah if it doesn't already exist locally.
  /// Returns the local path to the audio file.
  Future<String> downloadAyahAudioIfMissing(int surahNumber, int ayahNumber) async {
    final localFile = await getLocalAudioFile(surahNumber, ayahNumber);
    if (await localFile.exists()) {
      return localFile.path;
    }

    final surahStr = surahNumber.toString().padLeft(3, '0');
    final ayahStr = ayahNumber.toString().padLeft(3, '0');
    
    // Using EveryAyah for Mishary Rashid Alafasy 128kbps
    final url = 'https://everyayah.com/data/Alafasy_128kbps/$surahStr$ayahStr.mp3';
    
    try {
      await _dio.download(url, localFile.path);
      return localFile.path;
    } catch (e) {
      if (await localFile.exists()) {
        await localFile.delete(); // Delete partial file
      }
      throw Exception('Failed to download audio for Surah $surahNumber Ayah $ayahNumber: $e');
    }
  }

  /// Checks if an entire Surah is already downloaded.
  Future<bool> isSurahDownloaded(int surahNumber, int totalAyahs) async {
    for (int i = 1; i <= totalAyahs; i++) {
      final file = await getLocalAudioFile(surahNumber, i);
      if (!await file.exists()) {
        return false;
      }
    }
    return true;
  }
}
