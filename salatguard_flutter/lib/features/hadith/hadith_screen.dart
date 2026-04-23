import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../data/remote/hadith_api.dart';

class HadithScreen extends ConsumerStatefulWidget {
  const HadithScreen({super.key});
  @override
  ConsumerState<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends ConsumerState<HadithScreen> {
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final listAsync = ref.watch(hadithListProvider(_page));

    return Scaffold(
      appBar: AppBar(
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Hadeeth Encyclopedia', style: TextStyle(fontWeight: FontWeight.bold)),
          Text('Authentic Hadiths', style: TextStyle(fontSize: 11, color: Colors.grey)),
        ]),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: listAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 12),
          Text('Error: $e', textAlign: TextAlign.center),
          ElevatedButton(onPressed: () => ref.invalidate(hadithListProvider(_page)), child: const Text('Retry')),
        ])),
        data: (hadiths) {
          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: hadiths.length,
                  itemBuilder: (ctx, i) {
                    final h = hadiths[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 2,
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.primaryDark.withOpacity(0.1),
                          child: const Icon(Icons.menu_book, color: AppTheme.primaryDark),
                        ),
                        title: Text(h.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                        onTap: () => context.push('/hadith/${h.id}'),
                      ),
                    );
                  },
                ),
              ),
              // Pagination Controls
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _page > 1 ? () => setState(() => _page--) : null,
                      icon: const Icon(Icons.arrow_back), label: const Text('Prev'),
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryMid),
                    ),
                    Text('Page $_page', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ElevatedButton.icon(
                      onPressed: () => setState(() => _page++),
                      icon: const Icon(Icons.arrow_forward), label: const Text('Next'),
                      iconAlignment: IconAlignment.end,
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryMid),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class HadithDetailScreen extends ConsumerWidget {
  final String id;
  const HadithDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(hadithDetailProvider(id));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hadith Details', style: TextStyle(fontWeight: FontWeight.bold)),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (h) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Arabic
                if (h.arabic.isNotEmpty && !h.arabic.contains('?'))
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryDark.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.primaryDark.withOpacity(0.2)),
                    ),
                    child: Text(h.arabic, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 22, height: 1.8)),
                  ),
                const SizedBox(height: 20),
                // English
                const Text('Translation', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryDark, fontSize: 16)),
                const SizedBox(height: 8),
                Text(h.english, style: const TextStyle(fontSize: 16, height: 1.6, color: Colors.black87)),
                const Divider(height: 32),
                
                // Explanation
                if (h.explanation.isNotEmpty) ...[
                  const Text('Explanation', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryDark, fontSize: 16)),
                  const SizedBox(height: 8),
                  Text(h.explanation, style: const TextStyle(fontSize: 15, height: 1.5, color: Colors.black54)),
                  const Divider(height: 32),
                ],

                // Grade / Ref
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Attribution', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      Text(h.reference, style: const TextStyle(fontWeight: FontWeight.bold)),
                    ])),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.green.shade200)),
                      child: const Row(children: [
                        Icon(Icons.verified, color: Colors.green, size: 16),
                        SizedBox(width: 4),
                        Text('Authentic', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                      ]),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
