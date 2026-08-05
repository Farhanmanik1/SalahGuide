import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../domain/providers/memorize_provider.dart';

class MemorizePlayerScreen extends ConsumerStatefulWidget {
  final int surahNumber;
  const MemorizePlayerScreen({super.key, required this.surahNumber});

  @override
  ConsumerState<MemorizePlayerScreen> createState() => _MemorizePlayerScreenState();
}

class _MemorizePlayerScreenState extends ConsumerState<MemorizePlayerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(memorizeProvider.notifier).loadSurah(widget.surahNumber);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(memorizeProvider);
    final notifier = ref.read(memorizeProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final ayah = state.currentAyah;
    
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(state.surah?.meta.englishName ?? 'Loading...'),
            if (state.surah != null)
              Text(
                'Ayah ${state.currentAyahIndex + 1} of ${state.surah!.ayahs.length}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                ),
              ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(state.isTextHidden ? Icons.visibility_off : Icons.visibility),
            onPressed: () => notifier.toggleTextVisibility(),
            tooltip: 'Hide/Show Text',
          ),
        ],
      ),
      body: state.isDownloading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.accent),
                  SizedBox(height: 16),
                  Text('Loading and caching audio...'),
                ],
              ),
            )
          : state.error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          state.error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () => context.pop(),
                          child: const Text('Go Back'),
                        ),
                      ],
                    ),
                  ),
                )
              : ayah == null
                  ? const SizedBox.shrink()
                  : Column(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24.0),
                            child: Center(
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 300),
                                opacity: state.isTextHidden ? 0.0 : 1.0,
                                child: SingleChildScrollView(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        ayah.arabic,
                                        textDirection: TextDirection.rtl,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'MeQuran',
                                          fontSize: 32,
                                          height: 2.2,
                                          color: isDark ? AppTheme.textDark : AppTheme.textLight,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        
                        // Controls Area
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                          decoration: BoxDecoration(
                            color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, -5),
                              ),
                            ],
                          ),
                          child: SafeArea(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Repeat mode selector
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text('Repeat: ', style: TextStyle(fontWeight: FontWeight.bold)),
                                    _RepeatChip(
                                      label: '1x',
                                      isSelected: state.repeatMode == MemorizeRepeatMode.once,
                                      onTap: () => notifier.setRepeatMode(MemorizeRepeatMode.once),
                                    ),
                                    const SizedBox(width: 8),
                                    _RepeatChip(
                                      label: '3x',
                                      isSelected: state.repeatMode == MemorizeRepeatMode.threeTimes,
                                      onTap: () => notifier.setRepeatMode(MemorizeRepeatMode.threeTimes),
                                    ),
                                    const SizedBox(width: 8),
                                    _RepeatChip(
                                      label: '5x',
                                      isSelected: state.repeatMode == MemorizeRepeatMode.fiveTimes,
                                      onTap: () => notifier.setRepeatMode(MemorizeRepeatMode.fiveTimes),
                                    ),
                                    const SizedBox(width: 8),
                                    _RepeatChip(
                                      label: '∞',
                                      isSelected: state.repeatMode == MemorizeRepeatMode.infinite,
                                      onTap: () => notifier.setRepeatMode(MemorizeRepeatMode.infinite),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                
                                // Player controls
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    IconButton(
                                      iconSize: 42,
                                      icon: const Icon(Icons.skip_previous_rounded),
                                      color: state.currentAyahIndex > 0 ? null : Colors.grey,
                                      onPressed: state.currentAyahIndex > 0 ? notifier.previousAyah : null,
                                    ),
                                    const SizedBox(width: 24),
                                    FloatingActionButton(
                                      onPressed: notifier.playPause,
                                      backgroundColor: AppTheme.accent,
                                      child: Icon(
                                        state.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                        size: 32,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 24),
                                    IconButton(
                                      iconSize: 42,
                                      icon: const Icon(Icons.skip_next_rounded),
                                      color: state.currentAyahIndex < (state.surah?.ayahs.length ?? 0) - 1 ? null : Colors.grey,
                                      onPressed: state.currentAyahIndex < (state.surah?.ayahs.length ?? 0) - 1 ? notifier.nextAyah : null,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
    );
  }
}

class _RepeatChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _RepeatChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isSelected ? AppTheme.accent : (isDark ? AppTheme.textSubDark : AppTheme.textSubLight);
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.accent.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(isSelected ? 0.5 : 0.2)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
