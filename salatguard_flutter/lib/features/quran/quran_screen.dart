import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../data/repositories/quran_repository.dart';
import '../../data/local/preferences.dart';
import '../../domain/models/quran_model.dart';

const _versePool = [
  (2, 255, 'Ayat al-Kursi'),
  (94, 5, 'With hardship comes ease'),
  (2, 286, 'No soul beyond its capacity'),
  (39, 53, 'Do not despair of Allah\'s mercy'),
  (13, 28, 'Hearts find rest in remembrance'),
];

(int, int, String) _todayVerse() =>
    _versePool[DateTime.now().difference(DateTime(DateTime.now().year,1,1)).inDays % _versePool.length];

class QuranScreen extends ConsumerStatefulWidget {
  const QuranScreen({super.key});
  @override
  ConsumerState<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends ConsumerState<QuranScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  String _search = '';

  @override
  void initState() { super.initState(); _tabs = TabController(length: 2, vsync: this); }
  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final surahListAsync = ref.watch(surahListProvider);
    final prefs = ref.watch(appPreferencesProvider);
    final verse = _todayVerse();

    return Scaffold(
      appBar: AppBar(
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Al-Quran', style: TextStyle(fontWeight: FontWeight.bold)),
          Text('Ahmed Raza Khan (Kanzul Iman)', style: TextStyle(fontSize: 11, color: Colors.grey)),
        ]),
        leading: BackButton(onPressed: () => context.pop()),
        bottom: TabBar(controller: _tabs, tabs: [
          const Tab(text: 'Surahs'),
          Tab(text: 'Bookmarks (${prefs.bookmarks.length})'),
        ]),
      ),
      body: TabBarView(controller: _tabs, children: [
        surahListAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.wifi_off, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: () => ref.invalidate(surahListProvider), child: const Text('Retry')),
          ])),
          data: (surahs) {
            final filtered = _search.isEmpty ? surahs
                : surahs.where((s) => s.englishName.toLowerCase().contains(_search.toLowerCase()) || s.number.toString() == _search).toList();
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
                // Verse of Day
                Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: InkWell(borderRadius: BorderRadius.circular(20), onTap: () => context.push('/quran/${verse.$1}'),
                    child: Container(width: double.infinity, padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(colors: [Color(0xFF065F46), Color(0xFF047857)])),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('✨ Verse of the Day', style: TextStyle(color: AppTheme.accentGold, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text(verse.$3, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        Text('Surah ${verse.$1} : Ayah ${verse.$2}', style: const TextStyle(color: AppTheme.accentGold, fontSize: 12)),
                        const SizedBox(height: 8),
                        const Text('Tap to read →', style: TextStyle(color: Colors.white54, fontSize: 12)),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Continue Reading
                if (prefs.lastSurahNumber > 0)
                  Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: ListTile(
                      leading: const Icon(Icons.menu_book, color: AppTheme.primaryDark),
                      title: Text(prefs.lastSurahName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Surah ${prefs.lastSurahNumber} • Ayah ${prefs.lastAyahNumber}'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                      onTap: () => context.push('/quran/${prefs.lastSurahNumber}'),
                    ),
                  ),
                const SizedBox(height: 10),
                TextField(
                  decoration: InputDecoration(hintText: 'Search surah…', prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ]))),
              SliverList(delegate: SliverChildBuilderDelegate(
                (ctx, i) {
                  final s = filtered[i];
                  return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: AppTheme.primaryDark.withOpacity(0.1),
                        child: Text('${s.number}', style: const TextStyle(color: AppTheme.primaryDark, fontWeight: FontWeight.bold))),
                      title: Text(s.englishName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(s.englishNameTranslation),
                      trailing: Text(s.name, style: const TextStyle(fontSize: 20)),
                      onTap: () => context.push('/quran/${s.number}'),
                    ),
                  );
                },
                childCount: filtered.length,
              )),
            ]);
          },
        ),
        // Bookmarks tab
        prefs.bookmarks.isEmpty
            ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.bookmark_border, size: 56, color: Colors.grey),
                SizedBox(height: 12),
                Text('No bookmarks yet', style: TextStyle(color: Colors.grey)),
              ]))
            : ListView(padding: const EdgeInsets.all(12), children: prefs.bookmarks.map((key) {
                final parts = key.split(':');
                return Card(margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    leading: const Icon(Icons.bookmark, color: AppTheme.primaryDark),
                    title: Text('Surah ${parts[0]} • Ayah ${parts[1]}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () => context.push('/quran/${parts[0]}'),
                  ),
                );
              }).toList()),
      ]),
    );
  }
}

// ── Quran Reader ──────────────────────────────────────────────────────────────
class QuranReaderScreen extends ConsumerStatefulWidget {
  final int surahNumber;
  const QuranReaderScreen({super.key, required this.surahNumber});
  @override
  ConsumerState<QuranReaderScreen> createState() => _QuranReaderState();
}

class _QuranReaderState extends ConsumerState<QuranReaderScreen> {
  double _fontSize = 22;

  @override
  void initState() {
    super.initState();
    _fontSize = ref.read(appPreferencesProvider).quranFontSize;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(surahDetailProvider(widget.surahNumber));
    final prefs = ref.watch(appPreferencesProvider);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: async.maybeWhen(
          data: (s) => Text(s.meta.englishName, style: const TextStyle(fontWeight: FontWeight.bold)),
          orElse: () => const Text('Loading…'),
        ),
        actions: [
          PopupMenuButton<double>(icon: const Icon(Icons.format_size),
            onSelected: (size) { setState(() => _fontSize = size); prefs.saveQuranFontSize(size); },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 18, child: Text('Small')),
              const PopupMenuItem(value: 22, child: Text('Medium')),
              const PopupMenuItem(value: 28, child: Text('Large')),
            ],
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (surah) {
          prefs.saveLastRead(widget.surahNumber, 1, surah.meta.englishName);
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: surah.ayahs.length + 1,
            itemBuilder: (ctx, i) {
              if (i == 0) {
                return Container(
                  padding: const EdgeInsets.all(16), margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(colors: [Color(0xFF065F46), Color(0xFF047857)])),
                  child: Column(children: [
                    Text(surah.meta.name, style: const TextStyle(fontSize: 28, color: AppTheme.accentGold, fontWeight: FontWeight.bold)),
                    Text(surah.meta.englishNameTranslation, style: const TextStyle(color: Colors.white70)),
                    if (widget.surahNumber != 9) ...[
                      const SizedBox(height: 12),
                      const Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                          style: TextStyle(fontSize: 18, color: Colors.white)),
                    ],
                  ]),
                );
              }
              final ayah = surah.ayahs[i - 1];
              final key = '${widget.surahNumber}:${ayah.numberInSurah}';
              final bookmarked = prefs.isBookmarked(key);
              return Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [
                    IconButton(
                      icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_border,
                          color: bookmarked ? AppTheme.primaryDark : Colors.grey),
                      onPressed: () => prefs.toggleBookmark(key),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy, size: 18, color: Colors.grey),
                      onPressed: () => Clipboard.setData(ClipboardData(
                          text: '${ayah.arabic}\n${ayah.translation}\n[${surah.meta.englishName} ${ayah.numberInSurah}]')),
                    ),
                  ]),
                  CircleAvatar(radius: 16, backgroundColor: AppTheme.primaryDark.withOpacity(0.1),
                      child: Text('${ayah.numberInSurah}', style: const TextStyle(fontSize: 12, color: AppTheme.primaryDark))),
                ]),
                Align(alignment: Alignment.centerRight,
                  child: Text(ayah.arabic, textDirection: TextDirection.rtl,
                      style: TextStyle(fontSize: _fontSize, height: 1.8))),
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerLeft,
                  child: Text(ayah.translation, style: TextStyle(fontSize: _fontSize * 0.62,
                      color: Colors.black54, fontStyle: FontStyle.italic))),
                const Divider(height: 24),
              ]);
            },
          );
        },
      ),
    );
  }
}
