import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../data/local/preferences.dart';

final tasbihCountProvider = NotifierProvider<TasbihNotifier, int>(TasbihNotifier.new);

class TasbihNotifier extends Notifier<int> {
  @override
  int build() => ref.read(appPreferencesProvider).tasbihCount;
  void increment() { state++; ref.read(appPreferencesProvider).saveTasbihCount(state); }
  void reset() { state = 0; ref.read(appPreferencesProvider).saveTasbihCount(0); }
}

class TasbihScreen extends ConsumerWidget {
  const TasbihScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count  = ref.watch(tasbihCountProvider);
    final target = 33;
    final cycle  = count ~/ target;

    return Scaffold(
      backgroundColor: AppTheme.primaryDark,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryDark,
        foregroundColor: Colors.white,
        title: const Text('Tasbih Counter', style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.restart_alt, color: AppTheme.accentGold),
            onPressed: () {
              ref.read(tasbihCountProvider.notifier).reset();
              HapticFeedback.mediumImpact();
            },
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'سُبْحَانَ اللَّهِ',
              style: const TextStyle(
                fontSize: 32, color: AppTheme.accentGold, fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '"Subhan Allah"',
              style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 16),
            ),
            const SizedBox(height: 40),
            // Counter circle
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                ref.read(tasbihCountProvider.notifier).increment();
                if ((count + 1) % target == 0) HapticFeedback.heavyImpact();
              },
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.primaryMid,
                  border: Border.all(color: AppTheme.accentGold, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.accentGold.withOpacity(0.3),
                      blurRadius: 20, spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$count',
                      style: const TextStyle(
                        fontSize: 64, color: Colors.white, fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Cycle: $cycle',
                      style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            // Progress bar to 33
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: (count % target) / target,
                      backgroundColor: Colors.white.withOpacity(0.1),
                      valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.accentGold),
                      minHeight: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${count % target} / $target',
                    style: TextStyle(color: Colors.white.withOpacity(0.7)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            Text(
              'Tap the circle to count',
              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
