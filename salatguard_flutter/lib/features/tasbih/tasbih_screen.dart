import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import 'tasbih_providers.dart';

class TasbihScreen extends ConsumerStatefulWidget {
  final String tasbihId;

  const TasbihScreen({super.key, required this.tasbihId});
  
  @override
  ConsumerState<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends ConsumerState<TasbihScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
    _pulseAnim = Tween<double>(begin: 1.0, end: 0.92).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { 
    _pulseCtrl.dispose(); 
    super.dispose(); 
  }

  void _onTap(int currentCount, int target) async {
    HapticFeedback.lightImpact();
    await _pulseCtrl.forward();
    await _pulseCtrl.reverse();
    
    ref.read(tasbihListProvider.notifier).increment(widget.tasbihId);
    
    if ((currentCount + 1) % target == 0) {
      HapticFeedback.heavyImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('One cycle done!', style: TextStyle(fontWeight: FontWeight.bold)),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppTheme.accent,
            duration: const Duration(seconds: 2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  void _showEditDialog(String currentName, int currentTarget) {
    final nameCtrl = TextEditingController(text: currentName);
    final targetCtrl = TextEditingController(text: currentTarget.toString());
    
    showDialog(context: context, builder: (ctx) {
      return AlertDialog(
        title: const Text('Edit Tasbih'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Tasbih Name'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Target Count'),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmDelete();
            }, 
            child: const Text('Delete', style: TextStyle(color: Colors.red))
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  final newName = nameCtrl.text.trim();
                  final newTarget = int.tryParse(targetCtrl.text.trim()) ?? 33;
                  if (newName.isNotEmpty && newTarget > 0) {
                    ref.read(tasbihListProvider.notifier).updateTasbih(widget.tasbihId, name: newName, target: newTarget);
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      );
    });
  }

  void _confirmDelete() {
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete Tasbih?'),
      content: const Text('Are you sure you want to delete this tasbih?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () {
            ref.read(tasbihListProvider.notifier).deleteTasbih(widget.tasbihId);
            Navigator.pop(ctx);
            context.pop(); // Go back to list
          },
          child: const Text('Delete', style: TextStyle(color: Colors.white)),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final tasbihs = ref.watch(tasbihListProvider);
    final tasbih = tasbihs.firstWhere(
      (t) => t.id == widget.tasbihId,
      orElse: () => tasbihs.isNotEmpty ? tasbihs.first : throw Exception('No tasbih found'),
    );

    final count = tasbih.count;
    final target = tasbih.target;
    final cycle = count ~/ target;
    final progress = (count % target) / target;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text('Tasbih'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list_alt_rounded),
            onPressed: () => context.push('/tasbih-list'),
          ),
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => _showEditDialog(tasbih.name, tasbih.target),
          ),
          IconButton(
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () {
              ref.read(tasbihListProvider.notifier).reset(widget.tasbihId);
              HapticFeedback.mediumImpact();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            
            Text(tasbih.name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppTheme.accent, height: 1.5),
            ),
            const SizedBox(height: 4),
            Text('Custom Zikr',
              style: TextStyle(fontSize: 14, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
            ),

            const SizedBox(height: 36),

            // Counter circle
            GestureDetector(
              onTap: () => _onTap(count, target),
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
