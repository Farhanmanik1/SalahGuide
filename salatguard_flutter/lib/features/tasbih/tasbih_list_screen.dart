import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import 'tasbih_providers.dart';

class TasbihListScreen extends ConsumerWidget {
  const TasbihListScreen({super.key});

  void _showAddDialog(BuildContext context, WidgetRef ref) {
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '33');
    
    showDialog(context: context, builder: (ctx) {
      return AlertDialog(
        title: const Text('New Custom Tasbih'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Tasbih Name (e.g. Salawat)'),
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
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final newName = nameCtrl.text.trim();
              final newTarget = int.tryParse(targetCtrl.text.trim()) ?? 33;
              if (newName.isNotEmpty && newTarget > 0) {
                ref.read(tasbihListProvider.notifier).addTasbih(newName, newTarget);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create'),
          ),
        ],
      );
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasbihs = ref.watch(tasbihListProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text('My Tasbihs'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('New Tasbih'),
      ),
      body: tasbihs.isEmpty
          ? Center(
              child: Text(
                'No tasbihs yet.\nCreate one to get started!',
                textAlign: TextAlign.center,
                style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 80),
              itemCount: tasbihs.length,
              itemBuilder: (ctx, i) {
                final t = tasbihs[i];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  elevation: 0,
                  color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text('Target: ${t.target}'),
                    ),
                    trailing: const Icon(Icons.chevron_right, color: AppTheme.accent),
                    onTap: () {
                      context.push('/tasbih?id=${t.id}');
                    },
                  ),
                );
              },
            ),
    );
  }
}
