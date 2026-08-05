import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../data/repositories/quran_audio_repository.dart';
import '../../data/repositories/quran_repository.dart';
import '../models/quran_model.dart';

enum MemorizeRepeatMode { once, threeTimes, fiveTimes, infinite }

class MemorizeState {
  final QuranSurah? surah;
  final int currentAyahIndex;
  final bool isPlaying;
  final MemorizeRepeatMode repeatMode;
  final int remainingRepeats;
  final bool isTextHidden;
  final bool isDownloading;
  final String? error;

  MemorizeState({
    this.surah,
    this.currentAyahIndex = 0,
    this.isPlaying = false,
    this.repeatMode = MemorizeRepeatMode.once,
    this.remainingRepeats = 1,
    this.isTextHidden = false,
    this.isDownloading = false,
    this.error,
  });

  MemorizeState copyWith({
    QuranSurah? surah,
    int? currentAyahIndex,
    bool? isPlaying,
    MemorizeRepeatMode? repeatMode,
    int? remainingRepeats,
    bool? isTextHidden,
    bool? isDownloading,
    String? error,
  }) {
    return MemorizeState(
      surah: surah ?? this.surah,
      currentAyahIndex: currentAyahIndex ?? this.currentAyahIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      repeatMode: repeatMode ?? this.repeatMode,
      remainingRepeats: remainingRepeats ?? this.remainingRepeats,
      isTextHidden: isTextHidden ?? this.isTextHidden,
      isDownloading: isDownloading ?? this.isDownloading,
      error: error,
    );
  }

  AyahPair? get currentAyah => surah?.ayahs.elementAtOrNull(currentAyahIndex);
}

final memorizeProvider = NotifierProvider<MemorizeNotifier, MemorizeState>(() {
  return MemorizeNotifier();
});

class MemorizeNotifier extends Notifier<MemorizeState> {
  final AudioPlayer _player = AudioPlayer();
  
  @override
  MemorizeState build() {
    _initPlayerListeners();
    ref.onDispose(() {
      _player.dispose();
    });
    return MemorizeState();
  }

  void _initPlayerListeners() {
    _player.playerStateStream.listen((playerState) {
      if (playerState.processingState == ProcessingState.completed) {
        _onAudioCompleted();
      }
      state = state.copyWith(isPlaying: playerState.playing && playerState.processingState != ProcessingState.completed);
    });
  }



  Future<void> loadSurah(int surahNumber) async {
    state = MemorizeState(isDownloading: true);
    try {
      final repo = ref.read(quranRepositoryProvider);
      final surah = await repo.getSurah(surahNumber);
      
      state = state.copyWith(
        surah: surah,
        currentAyahIndex: 0,
        isDownloading: false,
        remainingRepeats: _getRepeatCount(state.repeatMode),
      );
      
      await _prepareCurrentAyahAudio();
    } catch (e) {
      state = state.copyWith(error: e.toString(), isDownloading: false);
    }
  }
  
  int _getRepeatCount(MemorizeRepeatMode mode) {
    switch (mode) {
      case MemorizeRepeatMode.once: return 1;
      case MemorizeRepeatMode.threeTimes: return 3;
      case MemorizeRepeatMode.fiveTimes: return 5;
      case MemorizeRepeatMode.infinite: return 9999;
    }
  }

  Future<void> _prepareCurrentAyahAudio() async {
    final surah = state.surah;
    if (surah == null) return;
    
    final currentAyah = surah.ayahs[state.currentAyahIndex];
    
    try {
      final repo = ref.read(quranAudioRepositoryProvider);
      final path = await repo.downloadAyahAudioIfMissing(surah.meta.number, currentAyah.numberInSurah);
      await _player.setFilePath(path);
    } catch (e) {
      state = state.copyWith(error: 'Failed to load audio: $e');
    }
  }

  Future<void> _onAudioCompleted() async {
    if (state.surah == null) return;

    if (state.remainingRepeats > 1) {
      state = state.copyWith(remainingRepeats: state.remainingRepeats - 1);
      await _player.seek(Duration.zero);
      _player.play();
    } else {
      // Move to next ayah
      if (state.currentAyahIndex < state.surah!.ayahs.length - 1) {
        state = state.copyWith(
          currentAyahIndex: state.currentAyahIndex + 1,
          remainingRepeats: _getRepeatCount(state.repeatMode),
        );
        await _prepareCurrentAyahAudio();
        _player.play();
      } else {
        // End of Surah
        state = state.copyWith(isPlaying: false);
      }
    }
  }

  void playPause() {
    if (state.isPlaying) {
      _player.pause();
    } else {
      _player.play();
    }
  }

  void nextAyah() async {
    if (state.surah == null || state.currentAyahIndex >= state.surah!.ayahs.length - 1) return;
    
    _player.pause();
    state = state.copyWith(
      currentAyahIndex: state.currentAyahIndex + 1,
      remainingRepeats: _getRepeatCount(state.repeatMode),
    );
    await _prepareCurrentAyahAudio();
    _player.play();
  }

  void previousAyah() async {
    if (state.surah == null || state.currentAyahIndex <= 0) return;
    
    _player.pause();
    state = state.copyWith(
      currentAyahIndex: state.currentAyahIndex - 1,
      remainingRepeats: _getRepeatCount(state.repeatMode),
    );
    await _prepareCurrentAyahAudio();
    _player.play();
  }

  void setRepeatMode(MemorizeRepeatMode mode) {
    state = state.copyWith(
      repeatMode: mode,
      remainingRepeats: _getRepeatCount(mode),
    );
  }

  void toggleTextVisibility() {
    state = state.copyWith(isTextHidden: !state.isTextHidden);
  }
}
