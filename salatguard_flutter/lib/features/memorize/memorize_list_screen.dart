import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../data/repositories/quran_repository.dart';

class MemorizeListScreen extends ConsumerWidget {
  const MemorizeListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surahListAsync = ref.watch(surahListProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            const Text('Memorize Quran'),
            Text(
              'Select a Surah',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: surahListAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.accent)),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (surahs) {
          return ListView.builder(
            itemCount: surahs.length,
            padding: const EdgeInsets.only(bottom: 24),
            itemBuilder: (context, index) {
              final s = surahs[index];
              return ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.05) : AppTheme.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${s.number}',
                    style: TextStyle(
                      color: isDark ? AppTheme.gold : AppTheme.accent,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                title: Text(
                  s.englishName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                subtitle: Text(
                  s.englishNameTranslation,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                  ),
                ),
                trailing: Text(
                  s.name,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.gold,
                  ),
                ),
                onTap: () {
                  context.push('/memorize/${s.number}');
                },
              );
            },
          );
        },
      ),
    );
  }
}
