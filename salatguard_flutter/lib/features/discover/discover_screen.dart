import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../../data/repositories/content_repository.dart';
import '../../services/ad_service.dart';
import '../../domain/repositories/entitlements_repository.dart';
import '../../services/monetization_manager.dart';
import 'live_stream_screen.dart';
import 'ebook_viewer_screen.dart';

class DiscoverScreen extends ConsumerWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final repo = ref.watch(contentRepositoryProvider);

    return Scaffold(
      backgroundColor: isDark ? AppTheme.bgDark : AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('Discover'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              children: [
                _buildSectionHeader('Live Streams', isDark),
                const SizedBox(height: 12),
                StreamBuilder<List<ContentItem>>(
                  stream: repo.getLiveStreamsStream(),
                  builder: (ctx, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snap.hasData || snap.data!.isEmpty) {
                      return const Text('No streams available.');
                    }
                    return SizedBox(
                      height: 180,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: snap.data!.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 16),
                        itemBuilder: (ctx, i) => _StreamCard(item: snap.data![i], isDark: isDark),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 32),
                _buildSectionHeader('Islamic Library', isDark),
                const SizedBox(height: 12),
                StreamBuilder<List<ContentItem>>(
                  stream: repo.getEbooksStream(),
                  builder: (ctx, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snap.hasData || snap.data!.isEmpty) {
                      return const Text('No e-books available.');
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: snap.data!.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (ctx, i) => _EbookCard(item: snap.data![i], isDark: isDark),
                    );
                  },
                ),
              ],
            ),
          ),
          // Persistent Banner Ad (If applicable)
          const BannerAdWidget(),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: isDark ? AppTheme.textDark : AppTheme.textLight,
      ),
    );
  }
}

class _StreamCard extends ConsumerWidget {
  final ContentItem item;
  final bool isDark;

  const _StreamCard({required this.item, required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        final entitlements = ref.read(entitlementsProvider).value;
        if (item.isPremium && entitlements != null && entitlements.showAds()) {
          ref.read(monetizationManagerProvider).forceShowPromoOrPaywall(context);
          return;
        }
        Navigator.push(context, MaterialPageRoute(builder: (_) => LiveStreamScreen(item: item)));
      },
      child: Container(
        width: 240,
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(item.thumbnailUrl, fit: BoxFit.cover),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
                    ),
                  ),
                  if (item.isPremium)
                    Positioned(
                      top: 8, left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: AppTheme.accentGold, borderRadius: BorderRadius.circular(12)),
                        child: const Text('PREMIUM', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(item.subtitle, style: TextStyle(fontSize: 12, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _EbookCard extends ConsumerWidget {
  final ContentItem item;
  final bool isDark;

  const _EbookCard({required this.item, required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        final entitlements = ref.read(entitlementsProvider).value;
        if (item.isPremium && entitlements != null && entitlements.showAds()) {
          ref.read(monetizationManagerProvider).forceShowPromoOrPaywall(context);
          return;
        }
        Navigator.push(context, MaterialPageRoute(builder: (_) => EbookViewerScreen(item: item)));
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
        ),
        child: Row(
          children: [
            Container(
              width: 60, height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                image: DecorationImage(image: NetworkImage(item.thumbnailUrl), fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.isPremium)
                    Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: AppTheme.accentGold.withAlpha(50), borderRadius: BorderRadius.circular(6)),
                      child: const Text('PREMIUM', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.accentGold)),
                    ),
                  Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(item.subtitle, style: TextStyle(fontSize: 13, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
