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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
          const Text('Hadith Collection'),
          Text('Riyadh as-Salihin', style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
          )),
        ]),
      ),
      body: listAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.gold)),
        error: (e, _) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.signal_wifi_off_rounded, size: 52, color: AppTheme.gold),
          const SizedBox(height: 12),
          const Text('Could not load hadiths', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('$e', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: () => ref.invalidate(hadithListProvider(_page)), child: const Text('Try Again')),
        ])),
        data: (hadiths) => Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                itemCount: hadiths.length,
                itemBuilder: (ctx, i) {
                  final h = hadiths[i];
                  return GestureDetector(
                    onTap: () => context.push('/hadith/${h.id}'),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
                      ),
                      child: Row(children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color: AppTheme.gold.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(child: Text('${i + 1 + (_page - 1) * hadiths.length}',
                            style: const TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w800, fontSize: 15))),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(h.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text('Tap to read full hadith', style: TextStyle(
                            fontSize: 11,
                            color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                          )),
                        ])),
                        Icon(Icons.arrow_forward_ios_rounded, size: 14, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                      ]),
                    ),
                  );
                },
              ),
            ),

            // Pagination
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.surfaceDark : AppTheme.bgLight,
                border: Border(top: BorderSide(color: isDark ? AppTheme.borderDark : AppTheme.borderLight)),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                _PaginationBtn(label: 'Previous', icon: Icons.arrow_back_rounded, enabled: _page > 1, onTap: () => setState(() => _page--)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.gold.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.gold.withOpacity(0.3)),
                  ),
                  child: Text('Page $_page', style: const TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w700)),
                ),
                _PaginationBtn(label: 'Next', icon: Icons.arrow_forward_rounded, enabled: true, onTap: () => setState(() => _page++), trailing: true),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaginationBtn extends StatelessWidget {
  final String label; final IconData icon; final bool enabled, trailing; final VoidCallback onTap;
  const _PaginationBtn({required this.label, required this.icon, required this.enabled, required this.onTap, this.trailing = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: enabled ? AppTheme.primaryDark.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: enabled ? AppTheme.primaryLight.withOpacity(0.3) : (isDark ? AppTheme.borderDark : AppTheme.borderLight)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (!trailing) Icon(icon, size: 16, color: enabled ? AppTheme.primaryLight : AppTheme.textSubDark),
          if (!trailing) const SizedBox(width: 6),
          Text(label, style: TextStyle(color: enabled ? AppTheme.primaryLight : AppTheme.textSubDark, fontWeight: FontWeight.w700, fontSize: 13)),
          if (trailing) const SizedBox(width: 6),
          if (trailing) Icon(icon, size: 16, color: enabled ? AppTheme.primaryLight : AppTheme.textSubDark),
        ]),
      ),
    );
  }
}

// ── Hadith Detail Screen ──────────────────────────────────────────────────────

class HadithDetailScreen extends ConsumerWidget {
  final String id;
  const HadithDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(hadithDetailProvider(id));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text('Hadith'),
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.gold)),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (h) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Arabic box
            if (h.arabic.isNotEmpty && !h.arabic.contains('?'))
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF0F2E1A), const Color(0xFF0A1D12)]
                        : [const Color(0xFF14532D), const Color(0xFF166534)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(children: [
                  const Text('📿', style: TextStyle(fontSize: 32)),
                  const SizedBox(height: 12),
                  Text(h.arabic,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, color: Colors.white, height: 1.9, fontWeight: FontWeight.w600),
                  ),
                ]),
              ),

            const SizedBox(height: 20),

            // Translation
            _Section(label: 'Translation', isDark: isDark,
              child: Text(h.english, style: TextStyle(fontSize: 16, height: 1.7, color: isDark ? AppTheme.textDark : AppTheme.textLight))),

            // Explanation
            if (h.explanation.isNotEmpty) ...[
              const SizedBox(height: 16),
              _Section(label: 'Explanation', isDark: isDark,
                child: Text(h.explanation, style: TextStyle(fontSize: 14, height: 1.6, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight))),
            ],

            const SizedBox(height: 16),

            // Reference row
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Source', style: TextStyle(fontSize: 11, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
                const SizedBox(height: 2),
                Text(h.reference, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.verified_rounded, color: Colors.green, size: 15),
                  SizedBox(width: 4),
                  Text('Authentic', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w700, fontSize: 12)),
                ]),
              ),
            ]),
            const SizedBox(height: 32),
          ]),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String label; final Widget child; final bool isDark;
  const _Section({required this.label, required this.child, required this.isDark});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: AppTheme.gold)),
      const SizedBox(height: 10),
      child,
    ]),
  );
}
