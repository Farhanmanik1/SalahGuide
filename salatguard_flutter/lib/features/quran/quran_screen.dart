import 'package:intl/intl.dart' as intl;
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../data/repositories/quran_repository.dart';
import '../../data/local/preferences.dart';
import '../../domain/models/quran_model.dart';
import '../../data/repositories/sync_repository.dart';

const _versePool = [
  (2, 255, 'Ayat al-Kursi'),
  (94, 5, 'With hardship comes ease'),
  (2, 286, 'No soul beyond its capacity'),
  (39, 53, 'Do not despair of Allah\'s mercy'),
  (13, 28, 'Hearts find rest in remembrance'),
  // (#50) Expanded verse pool for daily rotation
  (2, 152, 'Remember Me, I will remember you'),
  (14, 7, 'If you are grateful, I will give you more'),
  (65, 3, 'He will provide from where one does not expect'),
  (55, 13, 'Which of your Lord\'s favors will you deny?'),
  (3, 139, 'Do not weaken and do not grieve'),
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
  void initState() { super.initState(); _tabs = TabController(length: 3, vsync: this); }
  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final surahListAsync = ref.watch(surahListProvider);
    final prefs = ref.watch(appPreferencesProvider);
    final dlState = ref.watch(quranDownloadProvider);
    final verse = _todayVerse();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
          const Text('Al-Quran'),
          Text('Kanzul Iman', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
        ]),
        actions: [
          if (dlState.isDone)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onLongPress: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Delete Offline Quran?'),
                      content: const Text('This will remove all downloaded surahs. You will need internet to read them again.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  );
                  if (confirm == true) ref.read(quranDownloadProvider.notifier).deleteDownload();
                },
                child: Chip(
                  avatar: const Icon(Icons.offline_pin_rounded, color: Colors.green, size: 16),
                  label: const Text('Offline', style: TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.w700)),
                  backgroundColor: Colors.green.withAlpha(31),
                  side: BorderSide(color: Colors.green.withAlpha(76)),
                ),
              ),
            )
          else if (!dlState.isDownloading)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: () => ref.read(quranDownloadProvider.notifier).startDownload(),
                icon: const Icon(Icons.download_rounded, size: 18, color: AppTheme.gold),
                label: const Text('Download', style: TextStyle(color: AppTheme.gold, fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            const Tab(text: 'Surahs'),
            const Tab(text: 'Paras (Juz)'),
            Tab(text: 'Bookmarks (${prefs.bookmarks.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          // ── Download Progress Banner ──
          if (dlState.isDownloading)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: isDark ? const Color(0xFF0F2E1A) : const Color(0xFFDCFCE7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.gold)),
                      const SizedBox(width: 10),
                      Text(
                        'Downloading ${dlState.downloaded}/114 surahs…',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: dlState.progress,
                      backgroundColor: isDark ? Colors.white12 : Colors.black12,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.gold),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'You can browse normally — download runs in the background',
                    style: TextStyle(fontSize: 11, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                  ),
                ],
              ),
            ),
          if (dlState.status == DownloadStatus.error)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Colors.red.withAlpha(25),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: Colors.red, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Download failed — tap Download to retry', style: const TextStyle(fontSize: 13, color: Colors.red))),
                ],
              ),
            ),
          Expanded(
            child: TabBarView(controller: _tabs, children: [
        // ── Surah List ──
        surahListAsync.when(
          loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.gold)),
          error: (e, _) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: AppTheme.gold),
            const SizedBox(height: 12),
            const Text('No internet connection', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: () => ref.invalidate(surahListProvider), child: const Text('Retry')),
          ])),
          data: (surahs) {
            final filtered = _search.isEmpty ? surahs
                : surahs.where((s) => s.englishName.toLowerCase().contains(_search.toLowerCase()) || s.number.toString() == _search).toList();
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: Column(children: [
                // Verse of the Day
                GestureDetector(
                  onTap: () => context.push('/quran/${verse.$1}'),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [Color(0xFF0F2E1A), Color(0xFF0A1D12)],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [BoxShadow(color: AppTheme.primaryDark.withAlpha(102), blurRadius: 20, offset: const Offset(0, 6))],
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: AppTheme.gold.withAlpha(38), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.gold.withAlpha(76))),
                          child: const Text('✨ Verse of the Day', style: TextStyle(color: AppTheme.gold, fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                        const Spacer(),
                        const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white54, size: 14),
                      ]),
                      const SizedBox(height: 12),
                      Text(verse.$3, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18, letterSpacing: -0.3)),
                      const SizedBox(height: 4),
                      Text('Surah ${verse.$1} : Ayah ${verse.$2}', style: const TextStyle(color: AppTheme.gold, fontSize: 12, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
                const SizedBox(height: 10),

                // Continue Reading
                if (prefs.lastSurahNumber > 0)
                  GestureDetector(
                    onTap: () => context.push('/quran/${prefs.lastSurahNumber}'),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
                      ),
                      child: Row(children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(color: AppTheme.gold.withAlpha(31), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.menu_book_rounded, color: AppTheme.gold, size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Continue Reading', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          Text('${prefs.lastSurahName} • Ayah ${prefs.lastAyahNumber}',
                            style: TextStyle(fontSize: 11, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
                        ])),
                        Icon(Icons.arrow_forward_ios_rounded, size: 13, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                      ]),
                    ),
                  ),
                const SizedBox(height: 10),

                // Search
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search surah…',
                    prefixIcon: Icon(Icons.search_rounded, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 4),
              ]))),

              SliverList(delegate: SliverChildBuilderDelegate(
                (ctx, i) {
                  final s = filtered[i];
                  return GestureDetector(
                    onTap: () => context.push('/quran/${s.number}'),
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
                      ),
                      child: Row(children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color: AppTheme.gold.withAlpha(25),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.gold.withAlpha(51)),
                          ),
                          child: Center(child: Text('${s.number}',
                            style: const TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w800, fontSize: 14))),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(s.englishName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          Text(s.englishNameTranslation, style: TextStyle(fontSize: 11, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
                        ])),
                        Text(s.name, style: const TextStyle(fontSize: 22, color: AppTheme.gold)),
                      ]),
                    ),
                  );
                },
                childCount: filtered.length,
              )),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ]);
          },
        ),

        // ── Juz / Para List ──
        ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: 30,
          itemBuilder: (ctx, i) {
            final juzNumber = i + 1;
            return GestureDetector(
              onTap: () => context.push('/quran/juz/$juzNumber'),
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
                ),
                child: Row(children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withAlpha(25),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.gold.withAlpha(51)),
                    ),
                    child: Center(child: Text('$juzNumber',
                      style: const TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w800, fontSize: 14))),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Text('Para $juzNumber', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                  Icon(Icons.arrow_forward_ios_rounded, size: 14, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                ]),
              ),
            );
          },
        ),

        // ── Bookmarks Tab ──
        prefs.bookmarks.isEmpty
            ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.bookmark_border_rounded, size: 52, color: AppTheme.gold),
                const SizedBox(height: 12),
                const Text('No bookmarks yet', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('Bookmark ayahs while reading to see them here.',
                  style: TextStyle(fontSize: 12, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                  textAlign: TextAlign.center,
                ),
              ]))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: prefs.bookmarks.toList().reversed.map((rawKey) {
                  // rawKey is either `surah:ayah` or `surah:ayah|timestamp`
                  final parts = rawKey.split('|');
                  final keyParts = parts[0].split(':');
                  final surah = keyParts[0];
                  final ayah = keyParts[1];
                  
                  String dateLabel = '';
                  if (parts.length > 1) {
                    try {
                      final dt = DateTime.parse(parts[1]);
                      dateLabel = intl.DateFormat('MMM d, yyyy • h:mm a').format(dt);
                    } catch (_) {}
                  }

                  return GestureDetector(
                    onTap: () => context.push('/quran/$surah?ayah=$ayah'),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
                      ),
                      child: Row(children: [
                        const Icon(Icons.bookmark_rounded, color: AppTheme.gold, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Surah $surah • Ayah $ayah', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                              if (dateLabel.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(dateLabel, style: TextStyle(fontSize: 11, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
                              ]
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios_rounded, size: 12, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                      ]),
                    ),
                  );
                }).toList(),
              ),
            ]),
          ),
        ],
      ),
    );
  }

}


// ── Quran Reader ──────────────────────────────────────────────────────────────
class QuranReaderScreen extends ConsumerStatefulWidget {
  final int surahNumber;
  final int? initialAyah;
  const QuranReaderScreen({super.key, required this.surahNumber, this.initialAyah});
  @override
  ConsumerState<QuranReaderScreen> createState() => _QuranReaderState();
}

class _QuranReaderState extends ConsumerState<QuranReaderScreen> {
  double _fontSize = 22;
  final ItemScrollController _itemScrollController = ItemScrollController();
  bool _hasScrolled = false;

  @override
  void initState() {
    super.initState();
    _fontSize = ref.read(appPreferencesProvider).quranFontSize;
    
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = ref.read(appPreferencesProvider);
      final syncRepo = ref.read(syncRepositoryProvider);
      final updated = await prefs.recordQuranRead();
      if (updated && syncRepo.isLoggedIn) {
        await syncRepo.syncQuranStreak(prefs.quranStreak, prefs.lastQuranReadDate);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(surahDetailProvider(widget.surahNumber));
    final prefs = ref.watch(appPreferencesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: async.maybeWhen(
          data: (s) => Text(s.meta.englishName),
          orElse: () => const Text('Loading…'),
        ),
        actions: [
          PopupMenuButton<double>(
            icon: const Icon(Icons.format_size_rounded),
            onSelected: (size) { setState(() => _fontSize = size); prefs.saveQuranFontSize(size); },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 18, child: Text('Small')),
              const PopupMenuItem(value: 22, child: Text('Medium')),
              const PopupMenuItem(value: 28, child: Text('Large')),
              const PopupMenuItem(value: 34, child: Text('X-Large')),
            ],
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.gold)),
        error: (e, _) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.wifi_off_rounded, size: 48, color: AppTheme.gold),
          const SizedBox(height: 12),
          Text('$e', textAlign: TextAlign.center, style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
        ])),
        data: (surah) {
          // (#49) Don't save last read on every build, use addPostFrameCallback
          WidgetsBinding.instance.addPostFrameCallback((_) {
            prefs.saveLastRead(widget.surahNumber, 1, surah.meta.englishName);
            
            // Auto-scroll to specific ayah if requested (only once)
            if (widget.initialAyah != null && !_hasScrolled) {
              _hasScrolled = true;
              final index = widget.initialAyah!; 
              // the header is index 0, verse 1 is index 1, so index is exactly initialAyah
              if (index <= surah.ayahs.length) {
                _itemScrollController.jumpTo(index: index);
              }
            }
          });
          return ScrollablePositionedList.builder(
            itemScrollController: _itemScrollController,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            itemCount: surah.ayahs.length + 1,
            itemBuilder: (ctx, i) {
              if (i == 0) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [Color(0xFF0F2E1A), Color(0xFF0A1D12)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [BoxShadow(color: AppTheme.primaryDark.withAlpha(102), blurRadius: 20, offset: const Offset(0, 6))],
                  ),
                  child: Column(children: [
                    Text(surah.meta.name, style: const TextStyle(fontSize: 30, color: AppTheme.gold, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(surah.meta.englishNameTranslation, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                    if (widget.surahNumber != 9) ...[
                      const SizedBox(height: 16),
                      // (#58) Surah At-Tawbah (9) is the only surah that does not start with Bismillah
                      const Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                        style: TextStyle(fontSize: 20, color: Colors.white, height: 1.8)),
                    ],
                  ]),
                );
              }

              final ayah = surah.ayahs[i - 1];
              final key = '${widget.surahNumber}:${ayah.numberInSurah}';
              final bookmarked = prefs.isBookmarked(key);

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  // Ayah header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.cardHighDark : AppTheme.cardLight,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    child: Row(children: [
                      Container(
                        width: 30, height: 30,
                        decoration: BoxDecoration(
                          color: AppTheme.gold.withAlpha(38),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.gold.withAlpha(76)),
                        ),
                        child: Center(child: Text('${ayah.numberInSurah}',
                          style: const TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w800, fontSize: 11))),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: Icon(
                          bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                          color: bookmarked ? AppTheme.gold : (isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                          size: 20,
                        ),
                        onPressed: () async {
                          final sync = ref.read(syncRepositoryProvider);
                          await prefs.toggleBookmark(key);
                          setState(() {});
                          final parts = key.split(':');
                          final surah = int.tryParse(parts[0]) ?? 0;
                          final ayahNum = int.tryParse(parts[1]) ?? 0;
                          if (sync.isLoggedIn) {
                            if (prefs.isBookmarked(key)) {
                              await sync.addQuranBookmark(surah, ayahNum);
                            } else {
                              await sync.removeQuranBookmark(surah, ayahNum);
                            }
                          } else {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                content: Text('Sign in to sync bookmarks to cloud'),
                                backgroundColor: AppTheme.primaryDark,
                                duration: Duration(seconds: 2),
                              ));
                            }
                          }
                        },
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                      ),
                      IconButton(
                        icon: Icon(Icons.copy_rounded, size: 18, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(
                            text: '${ayah.arabic}\n${ayah.translation}\n[${surah.meta.englishName} ${ayah.numberInSurah}]',
                          ));
                          // (#51) Added SnackBar feedback for copy action
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Ayah copied to clipboard'), duration: Duration(seconds: 2)),
                          );
                        },
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                      ),
                    ]),
                  ),

                  // Arabic
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Text(ayah.arabic,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: _fontSize, height: 2.0, color: isDark ? AppTheme.textDark : AppTheme.textLight)),
                  ),

                  // Divider
                  Divider(color: isDark ? AppTheme.borderDark : AppTheme.borderLight, height: 16, indent: 16, endIndent: 16),

                  // Translation
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Text(ayah.translation,
                      style: TextStyle(
                        // (#56) Fixed unnecessary .toDouble() cast on clamp which already returns num
                        fontSize: (_fontSize * 0.6).clamp(12.0, 16.0),
                        height: 1.6,
                        color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}
