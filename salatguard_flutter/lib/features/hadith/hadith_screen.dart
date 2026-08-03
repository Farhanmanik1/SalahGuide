import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';

class HadithScreen extends ConsumerStatefulWidget {
  const HadithScreen({super.key});
  @override
  ConsumerState<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends ConsumerState<HadithScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bahar-e-Shariat'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      backgroundColor: AppTheme.primaryColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.auto_stories,
              size: 80,
              color: AppTheme.accentColor,
            ),
            const SizedBox(height: 24),
            const Text(
              'Coming Soon',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'A comprehensive guide to Islamic law & rulings.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------
// PREVIOUS HADITH CONTENT COMMENTED OUT BELOW AS REQUESTED
// ----------------------------------------------------------------------

// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:go_router/go_router.dart';
// import '../../core/theme.dart';
// import '../../data/remote/hadith_api.dart';
// import '../../data/repositories/sync_repository.dart';
// 
// // ═══════════════════════════════════════════════════════════════════════════════
// // MAIN HADITH HUB SCREEN
// // ═══════════════════════════════════════════════════════════════════════════════
// 
// class HadithScreen extends ConsumerStatefulWidget {
//   const HadithScreen({super.key});
//   @override
//   ConsumerState<HadithScreen> createState() => _HadithScreenState();
// }
// 
// class _HadithScreenState extends ConsumerState<HadithScreen> {
//   String _selectedCollection = 'bukhari';
//   int _page = 1;
//   String _search = '';
//   final _searchCtrl = TextEditingController();
// 
//   @override
//   void dispose() { _searchCtrl.dispose(); super.dispose(); }
// 
//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     final col = kCollections[_selectedCollection]!;
//     final colColor = Color(col['color'] as int);
//     final total = col['total'] as int;
//     final dlState = ref.watch(hadithDownloadProvider(_selectedCollection));
//     final pageKey = PageKey(_selectedCollection, _page);
//     final pageAsync = ref.watch(hadithPageProvider(pageKey));
//     final offlineCount = ref.watch(hadithOfflineCountProvider(_selectedCollection));
// 
//     return Scaffold(
//       backgroundColor: isDark ? AppTheme.bgDark : AppTheme.bgLight,
//       appBar: AppBar(
//         leading: BackButton(onPressed: () => context.pop()),
//         title: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
//           const Text('Hadith Collections'),
//           Text('22,000+ Authentic Narrations', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
//         ]),
//         actions: [
//           // Download / Offline badge
//           Padding(
//             padding: const EdgeInsets.only(right: 8),
//             child: offlineCount.when(
//               loading: () => const SizedBox.shrink(),
//               error: (_, __) => const SizedBox.shrink(),
//               data: (count) {
//                 final isFullyOffline = count >= total;
//                 if (dlState.isDone || isFullyOffline) {
//                   return GestureDetector(
//                     onLongPress: () async {
//                       final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
//                         title: const Text('Delete Offline Data?'),
//                         content: Text('Remove ${col['name']} from offline storage?'),
//                         actions: [
//                           TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
//                           TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
//                         ],
//                       ));
//                       if (ok == true) ref.read(hadithDownloadProvider(_selectedCollection).notifier).delete();
//                     },
//                     child: Chip(
//                       avatar: const Icon(Icons.offline_pin_rounded, color: Colors.green, size: 16),
//                       label: const Text('Offline', style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w700)),
//                       backgroundColor: Colors.green.withAlpha(31),
//                       side: BorderSide(color: Colors.green.withAlpha(76)),
//                     ),
//                   );
//                 }
//                 if (dlState.isDownloading) {
//                   return Center(child: Padding(padding: const EdgeInsets.only(right: 12),
//                     child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, value: dlState.progress, color: colColor))));
//                 }
//                 return TextButton.icon(
//                   onPressed: () => ref.read(hadithDownloadProvider(_selectedCollection).notifier).start(),
//                   icon: Icon(Icons.download_rounded, size: 18, color: colColor),
//                   label: Text('Download', style: TextStyle(color: colColor, fontSize: 12, fontWeight: FontWeight.w700)),
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//       body: Column(children: [
// 
//         // ── Download progress banner ──
//         if (dlState.isDownloading)
//           Container(
//             padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
//             color: isDark ? const Color(0xFF0F2E1A) : const Color(0xFFDCFCE7),
//             child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//               Row(children: [
//                 SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: colColor)),
//                 const SizedBox(width: 10),
//                 Text('Downloading ${dlState.downloaded}/${dlState.total}…', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
//               ]),
//               const SizedBox(height: 6),
//               ClipRRect(borderRadius: BorderRadius.circular(4),
//                 child: LinearProgressIndicator(value: dlState.progress, minHeight: 5,
//                   backgroundColor: isDark ? Colors.white12 : Colors.black12,
//                   valueColor: AlwaysStoppedAnimation<Color>(colColor))),
//               const SizedBox(height: 4),
//               Text('App works normally while downloading', style: TextStyle(fontSize: 11, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
//             ]),
//           ),
// 
//         // ── Collection selector ──
//         SizedBox(
//           height: 52,
//           child: ListView(
//             scrollDirection: Axis.horizontal,
//             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//             children: kCollections.entries.map((e) {
//               final isSelected = e.key == _selectedCollection;
//               final c = Color(e.value['color'] as int);
//               return GestureDetector(
//                 onTap: () => setState(() { _selectedCollection = e.key; _page = 1; }),
//                 child: AnimatedContainer(
//                   duration: const Duration(milliseconds: 200),
//                   margin: const EdgeInsets.symmetric(horizontal: 3),
//                   padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
//                   decoration: BoxDecoration(
//                     color: isSelected ? c : c.withAlpha(25),
//                     borderRadius: BorderRadius.circular(20),
//                     border: Border.all(color: isSelected ? c : c.withAlpha(76)),
//                   ),
//                   child: Column(mainAxisSize: MainAxisSize.min, children: [
//                     Text(e.value['name'] as String, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: isSelected ? Colors.white : c)),
//                     Text('${(e.value['total'] as int).toString()} hadiths', style: TextStyle(fontSize: 9, color: isSelected ? Colors.white70 : c.withAlpha(178))),
//                   ]),
//                 ),
//               );
//             }).toList(),
//           ),
//         ),
// 
//         // ── Search bar ──
//         Padding(
//           padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
//           child: TextField(
//             controller: _searchCtrl,
//             onChanged: (v) => setState(() => _search = v.toLowerCase()),
//             decoration: InputDecoration(
//               // (#62) Updated hint text to clarify it only filters the current page
//               hintText: 'Filter current page in ${col['name']}…',
//               prefixIcon: const Icon(Icons.search_rounded, size: 20),
//               suffixIcon: _search.isNotEmpty ? IconButton(icon: const Icon(Icons.clear_rounded, size: 18), onPressed: () { _searchCtrl.clear(); setState(() => _search = ''); }) : null,
//               filled: true,
//               fillColor: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
//               contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
//               border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
//             ),
//           ),
//         ),
// 
//         // ── Hadith list ──
//         Expanded(
//           child: pageAsync.when(
//             loading: () => Center(child: CircularProgressIndicator(color: colColor)),
//             error: (e, _) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//               const Icon(Icons.wifi_off_rounded, size: 52, color: AppTheme.gold),
//               const SizedBox(height: 12),
//               const Text('No internet — download for offline use', style: TextStyle(fontWeight: FontWeight.w700)),
//               const SizedBox(height: 12),
//               ElevatedButton(onPressed: () => ref.invalidate(hadithPageProvider(pageKey)), child: const Text('Retry')),
//             ])),
//             data: (hadiths) {
//               final filtered = _search.isEmpty ? hadiths
//                   : hadiths.where((h) => h.english.toLowerCase().contains(_search) || h.header.toLowerCase().contains(_search)).toList();
//               if (filtered.isEmpty) return Center(child: Text('No results for "$_search"'));
//               return ListView.builder(
//                 padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
//                 itemCount: filtered.length,
//                 itemBuilder: (ctx, i) => _HadithCard(h: filtered[i], colColor: colColor, isDark: isDark),
//               );
//             },
//           ),
//         ),
// 
//         // ── Pagination bar ──
//         Container(
//           padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
//           decoration: BoxDecoration(
//             color: isDark ? AppTheme.surfaceDark : AppTheme.bgLight,
//             border: Border(top: BorderSide(color: isDark ? AppTheme.borderDark : AppTheme.borderLight)),
//           ),
//           child: Row(children: [
//             _PagBtn(icon: Icons.first_page_rounded, enabled: _page > 1, color: colColor, onTap: () => setState(() => _page = 1)),
//             const SizedBox(width: 6),
//             _PagBtn(icon: Icons.chevron_left_rounded, enabled: _page > 1, color: colColor, onTap: () => setState(() => _page--)),
//             const Spacer(),
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//               decoration: BoxDecoration(color: colColor.withAlpha(25), borderRadius: BorderRadius.circular(20), border: Border.all(color: colColor.withAlpha(76))),
//               child: Text('Page $_page / ${((total / 25).ceil())}', style: TextStyle(color: colColor, fontWeight: FontWeight.w800, fontSize: 13)),
//             ),
//             const Spacer(),
//             _PagBtn(icon: Icons.chevron_right_rounded, enabled: _page < (total / 25).ceil(), color: colColor, onTap: () => setState(() => _page++)),
//             const SizedBox(width: 6),
//             _PagBtn(icon: Icons.last_page_rounded, enabled: _page < (total / 25).ceil(), color: colColor, onTap: () => setState(() => _page = (total / 25).ceil())),
//           ]),
//         ),
//       ]),
//     );
//   }
// }
// 
// // ── Hadith Card ───────────────────────────────────────────────────────────────
// 
// class _HadithCard extends StatelessWidget {
//   final HadithItem h; final Color colColor; final bool isDark;
//   const _HadithCard({required this.h, required this.colColor, required this.isDark});
// 
//   @override
//   Widget build(BuildContext context) => GestureDetector(
//     onTap: () => context.push('/hadith/${h.collection}:${h.id}'),
//     child: Container(
//       margin: const EdgeInsets.only(bottom: 10),
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Row(children: [
//           Container(
//             width: 36, height: 36,
//             decoration: BoxDecoration(color: colColor.withAlpha(31), borderRadius: BorderRadius.circular(10)),
//             child: Center(child: Text('${h.id}', style: TextStyle(color: colColor, fontWeight: FontWeight.w900, fontSize: 12))),
//           ),
//           const SizedBox(width: 10),
//           Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//             Text(h.header.isEmpty ? h.book : h.header, maxLines: 1, overflow: TextOverflow.ellipsis,
//               style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
//             if (h.chapter.isNotEmpty)
//               Text(h.chapter, maxLines: 1, overflow: TextOverflow.ellipsis,
//                 style: TextStyle(fontSize: 10, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
//           ])),
//           Icon(Icons.arrow_forward_ios_rounded, size: 13, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
//         ]),
//         if (h.english.isNotEmpty) ...[
//           const SizedBox(height: 8),
//           Container(
//             padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
//             decoration: BoxDecoration(
//               color: colColor.withAlpha(15),
//               borderRadius: BorderRadius.circular(10),
//               border: Border(left: BorderSide(color: colColor, width: 3)),
//             ),
//             child: Text(h.english, maxLines: 3, overflow: TextOverflow.ellipsis,
//               style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black87, height: 1.5, fontStyle: FontStyle.italic)),
//           ),
//         ],
//         const SizedBox(height: 6),
//         Text(h.refno, style: TextStyle(fontSize: 11, color: colColor, fontWeight: FontWeight.w600)),
//       ]),
//     ),
//   );
// }
// 
// class _PagBtn extends StatelessWidget {
//   final IconData icon; final bool enabled; final Color color; final VoidCallback onTap;
//   const _PagBtn({required this.icon, required this.enabled, required this.color, required this.onTap});
//   @override
//   Widget build(BuildContext context) => GestureDetector(
//     onTap: enabled ? onTap : null,
//     child: Container(
//       width: 36, height: 36,
//       decoration: BoxDecoration(
//         color: enabled ? color.withAlpha(31) : Colors.transparent,
//         borderRadius: BorderRadius.circular(10),
//         border: Border.all(color: enabled ? color.withAlpha(76) : Colors.grey.withAlpha(51)),
//       ),
//       child: Icon(icon, size: 20, color: enabled ? color : Colors.grey),
//     ),
//   );
// }
// 
// // ═══════════════════════════════════════════════════════════════════════════════
// // HADITH DETAIL SCREEN
// // ═══════════════════════════════════════════════════════════════════════════════
// 
// class HadithDetailScreen extends ConsumerWidget {
//   final String id; // format: "collection:hadithId"
//   const HadithDetailScreen({super.key, required this.id});
// 
//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final async = ref.watch(hadithDetailProvider(id));
//     final isDark = Theme.of(context).brightness == Brightness.dark;
// 
//     return Scaffold(
//       appBar: AppBar(
//         leading: BackButton(onPressed: () => context.pop()),
//         title: const Text('Hadith'),
//         actions: [
//           Builder(builder: (context) {
//             return async.when(
//               loading: () => const SizedBox.shrink(),
//               error: (_, __) => const SizedBox.shrink(),
//               data: (h) {
//                 final parts = id.split(':');
//                 final col = parts[0];
//                 final hid = int.tryParse(parts[1]) ?? 0;
//                 final bookmarkState = ref.watch(hadithBookmarkStateProvider((collection: col, id: hid)));
//                 final isBookmarked = bookmarkState.value ?? false;
//                 return Row(
//                   children: [
//                     IconButton(
//                       icon: Icon(
//                         isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
//                         color: AppTheme.gold,
//                       ),
//                       onPressed: () async {
//                         final sync = ref.read(syncRepositoryProvider);
//                         if (!sync.isLoggedIn) {
//                           ScaffoldMessenger.of(context).showSnackBar(
//                             const SnackBar(content: Text('Sign in to bookmark hadiths'), backgroundColor: AppTheme.primaryDark));
//                           return;
//                         }
//                         if (isBookmarked) {
//                           await sync.removeHadithBookmark(col, hid);
//                         } else {
//                           await sync.addHadithBookmark(col, hid);
//                         }
//                         ref.invalidate(hadithBookmarkStateProvider((collection: col, id: hid)));
//                       },
//                     ),
//                     IconButton(
//                       icon: const Icon(Icons.share_rounded, color: AppTheme.gold),
//                       onPressed: () {
//                         final text = '${h.arabic.isNotEmpty ? h.arabic + '\n\n' : ''}${h.english}\n\n— ${kCollections[h.collection]?['name']} ${h.refno}';
//                         Clipboard.setData(ClipboardData(text: text));
//                         ScaffoldMessenger.of(context).showSnackBar(
//                           const SnackBar(content: Text('Hadith copied to clipboard'), backgroundColor: AppTheme.primaryDark),
//                         );
//                       },
//                     ),
//                   ],
//                 );
//               },
//             );
//           }),
//         ],
//       ),
//       body: async.when(
//         loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.gold)),
//         error: (e, _) => Center(child: Text('Error: $e')),
//         data: (h) {
//           final col = h.collection;
//           final colColor = Color(kCollections[h.collection]?['color'] as int? ?? 0xFF4CAF50);
//           return SingleChildScrollView(
//             padding: const EdgeInsets.all(16),
//             child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
//               // Reference chip
//               Row(children: [
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                   decoration: BoxDecoration(color: colColor.withAlpha(31), borderRadius: BorderRadius.circular(20), border: Border.all(color: colColor.withAlpha(76))),
//                   child: Text(h.book, style: TextStyle(color: colColor, fontWeight: FontWeight.w700, fontSize: 12)),
//                 ),
//                 const Spacer(),
//                 // (#60) Only Bukhari and Muslim are guaranteed fully authentic (Sahih)
//                 if (col == 'bukhari' || col == 'muslim')
//                   Container(
//                     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//                     decoration: BoxDecoration(color: Colors.green.withAlpha(31), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.green.withAlpha(76))),
//                     child: const Row(mainAxisSize: MainAxisSize.min, children: [
//                       Icon(Icons.verified_rounded, color: Colors.green, size: 13),
//                       SizedBox(width: 4),
//                       Text('Authentic', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w700, fontSize: 11)),
//                     ]),
//                   ),
//               ]),
//               const SizedBox(height: 12),
//               if (h.chapter.isNotEmpty) Text(h.chapter, style: TextStyle(fontSize: 12, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight, fontStyle: FontStyle.italic)),
//               const SizedBox(height: 8),
//               Text(h.refno, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
//               const SizedBox(height: 16),
// 
//               // Narration box
//               Container(
//                 padding: const EdgeInsets.all(18),
//                 decoration: BoxDecoration(
//                   gradient: LinearGradient(
//                     colors: [colColor.withAlpha(isDark ? 102 : 178), AppTheme.primaryDark.withAlpha(216)],
//                     begin: Alignment.topLeft, end: Alignment.bottomRight,
//                   ),
//                   borderRadius: BorderRadius.circular(20),
//                   boxShadow: [BoxShadow(color: colColor.withAlpha(64), blurRadius: 12, offset: const Offset(0, 4))],
//                 ),
//                 child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//                   Text('NARRATED BY', style: TextStyle(fontSize: 10, color: Colors.white70, fontWeight: FontWeight.w800, letterSpacing: 1)),
//                   const SizedBox(height: 6),
//                   Text(h.header.isEmpty ? h.book : h.header, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
//                 ]),
//               ),
//               const SizedBox(height: 14),
// 
//               // English text
//               Container(
//                 padding: const EdgeInsets.all(16),
//                 decoration: BoxDecoration(
//                   color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
//                   borderRadius: BorderRadius.circular(16),
//                   border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
//                 ),
//                 child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//                   Text('HADITH', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: AppTheme.gold)),
//                   const SizedBox(height: 10),
//                   // (#64) Display Arabic text
//                   if (h.arabic.isNotEmpty) ...[
//                     Text(h.arabic,
//                       textDirection: TextDirection.rtl,
//                       textAlign: TextAlign.right,
//                       style: TextStyle(fontSize: 22, height: 2.0, color: isDark ? AppTheme.textDark : AppTheme.textLight)),
//                     Divider(color: isDark ? AppTheme.borderDark : AppTheme.borderLight, height: 32),
//                   ],
//                   Text(h.english, style: TextStyle(fontSize: 16, height: 1.75, color: isDark ? AppTheme.textDark : AppTheme.textLight)),
//                 ]),
//               ),
//               const SizedBox(height: 32),
//             ]),
//           );
//         },
//       ),
//     );
//   }
// }
// 
// 
