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

class TasbihScreen extends ConsumerStatefulWidget {
  const TasbihScreen({super.key});
  @override
  ConsumerState<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends ConsumerState<TasbihScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  int _dhikrIndex = 0;

  // (#93) Available targets
  static const _targets = [33, 99, 100];
  int _targetIndex = 0;

  static const _dhikrs = [
    ('سُبْحَانَ اللَّهِ', 'Subhan Allah', 'Glory be to Allah'),
    ('الْحَمْدُ لِلَّهِ', 'Alhamdulillah', 'All praise be to Allah'),
    ('اللَّهُ أَكْبَرُ', 'Allahu Akbar', 'Allah is the Greatest'),
    ('لَا إِلَٰهَ إِلَّا اللَّهُ', 'La ilaha illa Allah', 'There is no god but Allah'),
    ('أَسْتَغْفِرُ اللَّهَ', 'Astaghfirullah', 'I seek forgiveness from Allah'),
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
    _pulseAnim = Tween<double>(begin: 1.0, end: 0.92).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    // Load saved target
    final savedTarget = ref.read(appPreferencesProvider).tasbihTarget;
    _targetIndex = _targets.indexOf(savedTarget);
    if (_targetIndex < 0) _targetIndex = 0;
  }

  @override
  void dispose() { _pulseCtrl.dispose(); super.dispose(); }

  void _onTap(int count) async {
    HapticFeedback.lightImpact();
    await _pulseCtrl.forward();
    await _pulseCtrl.reverse();
    ref.read(tasbihCountProvider.notifier).increment();
    final target = _targets[_targetIndex];
    if ((count + 1) % target == 0) HapticFeedback.heavyImpact();
  }

  @override
  Widget build(BuildContext context) {
    final count = ref.watch(tasbihCountProvider);
    final target = _targets[_targetIndex];
    final cycle = count ~/ target;
    final progress = (count % target) / target;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dhikr = _dhikrs[_dhikrIndex];

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text('Tasbih'),
        actions: [
          // (#93) Target selector
          PopupMenuButton<int>(
            icon: const Icon(Icons.tune),
            onSelected: (t) {
              setState(() => _targetIndex = _targets.indexOf(t));
              ref.read(appPreferencesProvider).saveTasbihTarget(t);
            },
            itemBuilder: (_) => _targets.map((t) => PopupMenuItem(
              value: t,
              child: Row(
                children: [
                  if (t == target) const Icon(Icons.check, size: 18, color: AppTheme.accent),
                  if (t == target) const SizedBox(width: 8),
                  Text('Target: $t'),
                ],
              ),
            )).toList(),
          ),
          IconButton(
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () {
              ref.read(tasbihCountProvider.notifier).reset();
              HapticFeedback.mediumImpact();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Dhikr selector
            Container(
              height: 48,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _dhikrs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  final selected = i == _dhikrIndex;
                  return GestureDetector(
                    // (#94) Reset counter when switching dhikr
                    onTap: () {
                      if (i != _dhikrIndex) {
                        setState(() => _dhikrIndex = i);
                        ref.read(tasbihCountProvider.notifier).reset();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: selected ? AppTheme.accent : (isDark ? AppTheme.cardDark : AppTheme.cardLight),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: selected ? AppTheme.accentLight : (isDark ? AppTheme.borderDark : AppTheme.borderLight)),
                      ),
                      child: Text(_dhikrs[i].$2,
                        style: TextStyle(
                          color: selected ? Colors.white : (isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 13,
                        )),
                    ),
                  );
                },
              ),
            ),

            const Spacer(),

            // Arabic text
            Text(dhikr.$1,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: AppTheme.accent, height: 1.5),
            ),
            const SizedBox(height: 4),
            Text(dhikr.$3,
              style: TextStyle(fontSize: 13, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
            ),

            const SizedBox(height: 36),

            // Counter circle
            GestureDetector(
              onTap: () => _onTap(count),
              child: ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  width: 200, height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [Color(0xFF1B4332), Color(0xFF0F2E1A)],
                      radius: 0.85,
                    ),
                    border: Border.all(color: AppTheme.accent, width: 2.5),
                    boxShadow: [
                      BoxShadow(color: AppTheme.accent.withAlpha(50), blurRadius: 30, spreadRadius: 2),
                      BoxShadow(color: AppTheme.accent.withAlpha(127), blurRadius: 16),
                    ],
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('$count',
                      style: const TextStyle(fontSize: 64, color: Colors.white, fontWeight: FontWeight.w800, height: 1),
                    ),
                    Text('Cycle $cycle', style: const TextStyle(color: AppTheme.accentLight, fontSize: 13, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),

            const SizedBox(height: 36),

            // Progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('${count % target}', style: const TextStyle(color: AppTheme.accent, fontWeight: FontWeight.w700)),
                  Text('/ $target', style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
                ]),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: isDark ? AppTheme.borderDark : AppTheme.borderLight,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.accent),
                    minHeight: 8,
                  ),
                ),
              ]),
            ),

            const SizedBox(height: 16),
            Text('Tap the circle to count',
              style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight, fontSize: 12),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
