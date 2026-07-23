import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../data/models/subscription_models.dart';
import '../../data/repositories/app_blocking_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../data/repositories/installed_apps_repository.dart';
import '../paywall/upgrade_dialog.dart';
import 'app_selection_screen.dart';
import '../../domain/repositories/entitlements_repository.dart';
import '../../data/local/icon_storage.dart';

class AppBlockingManager extends ConsumerWidget {
  const AppBlockingManager({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userIdAsync = ref.watch(userIdProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('App Blocking')),
      body: userIdAsync.when(
        data: (userId) => _AppBlockingManagerContent(userId: userId),
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.accent)),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }
}

class _AppBlockingManagerContent extends ConsumerStatefulWidget {
  final String userId;

  const _AppBlockingManagerContent({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  ConsumerState<_AppBlockingManagerContent> createState() => _AppBlockingManagerContentState();
}

class _AppBlockingManagerContentState extends ConsumerState<_AppBlockingManagerContent> {
  @override
  void initState() {
    super.initState();
    // Invalidate the provider when screen is shown to ensure fresh data
    Future.microtask(() {
      if (mounted) {
        debugPrint('[AppBlockingManager] Refreshing blocked apps for userId: ${widget.userId}');
        ref.invalidate(blockedAppsProvider(widget.userId));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final blockedAppsAsync = ref.watch(blockedAppsProvider(widget.userId));
    final subscriptionAsync = ref.watch(userSubscriptionProvider);
    final appBlockingRepo = ref.watch(appBlockingRepositoryProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return blockedAppsAsync.when(
      data: (blockedApps) => subscriptionAsync.when(
        data: (subscription) => _buildUI(
          context,
          blockedApps,
          subscription,
          appBlockingRepo,
          ref,
          isDark,
        ),
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.accent)),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
      loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.accent)),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }

  Widget _buildUI(
    BuildContext context,
    List<BlockedApp> blockedApps,
    UserSubscription subscription,
    AppBlockingRepository repo,
    WidgetRef ref,
    bool isDark,
  ) {
    final currentCount = blockedApps.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Block Apps During Prayer',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$currentCount apps blocked',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Add App Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _navigateToAddApp(context, blockedApps.map((a) => a.packageName).toList()),
              icon: const Icon(Icons.add, size: 22),
              label: const Text(
                'Add App to Block',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
            ),
          ),
          const SizedBox(height: 32),

          // Apps List
          const Text(
            'Currently Blocked Apps',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          if (blockedApps.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(
                      Icons.app_blocking_outlined,
                      size: 64,
                      color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No apps blocked yet',
                      style: TextStyle(
                        color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add distracting apps like social media or games to block them automatically during prayer times.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: blockedApps.length,
              itemBuilder: (context, index) {
                final app = blockedApps[index];
                return _buildAppTile(app, repo, isDark);
              },
            ),
        ],
      ),
    );
  }

  void _navigateToAddApp(BuildContext context, List<String> currentBlockedPackages) async {
    final result = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (context) => AppSelectionScreen(
          alreadyBlockedPackages: currentBlockedPackages,
        ),
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      final repo = ref.read(appBlockingRepositoryProvider);
      final installedRepo = ref.read(installedAppsRepositoryProvider);
      final entitlements = await ref.read(entitlementsProvider.future);
      final currentPlan = entitlements.getCurrentPlan();

      for (String package in result) {
        if (currentBlockedPackages.contains(package)) continue;

        final appInfo = installedRepo.getAppByPackage(package);
        String name = InstalledAppsRepository.parseAppName(package);
        
        if (appInfo != null && appInfo.name.isNotEmpty) {
          name = appInfo.name;
        }

        await repo.addBlockedApp(
          userId: widget.userId,
          packageName: package,
          appName: name,
          currentPlan: currentPlan,
        );
      }
      // (#21) Use invalidate instead of deprecated refresh
      ref.invalidate(blockedAppsProvider(widget.userId));
    }
  }

  Widget _buildAppTile(BlockedApp app, AppBlockingRepository repo, bool isDark) {
    return Card(
      elevation: 0,
      color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: FutureBuilder<Uint8List?>(
          future: IconStorage.getIcon(app.packageName),
          builder: (context, snapshot) {
            if (snapshot.hasData && snapshot.data != null) {
              return Image.memory(
                snapshot.data!,
                width: 40,
                height: 40,
              );
            }
            return Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.apps, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
            );
          },
        ),
        title: Text(
          app.appName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          app.packageName,
          style: TextStyle(fontSize: 12, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.remove_circle_outline, color: AppTheme.error),
          onPressed: () => _removeApp(app, repo),
        ),
      ),
    );
  }

  void _removeApp(BlockedApp app, AppBlockingRepository repo) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unblock App?'),
        content: Text('Are you sure you want to unblock ${app.appName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Unblock'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await repo.removeBlockedApp(userId: widget.userId, packageName: app.packageName);
      if (mounted) ref.invalidate(blockedAppsProvider(widget.userId));
    }
  }


}
