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
// (#20) State provider to avoid FutureBuilder in scroll view
final _lockProviders = <String, NotifierProvider<FullPhoneLockNotifier, AsyncValue<bool>>>{};

NotifierProvider<FullPhoneLockNotifier, AsyncValue<bool>> fullPhoneLockProvider(String userId) {
  return _lockProviders.putIfAbsent(userId, 
    () => NotifierProvider<FullPhoneLockNotifier, AsyncValue<bool>>(() => FullPhoneLockNotifier(userId)));
}

class FullPhoneLockNotifier extends Notifier<AsyncValue<bool>> {
  final String userId;
  FullPhoneLockNotifier(this.userId);

  @override
  AsyncValue<bool> build() {
    _load();
    return const AsyncValue.loading();
  }

  Future<void> _load() async {
    try {
      final repo = ref.read(appBlockingRepositoryProvider);
      final isEnabled = await repo.isFullPhoneLockEnabled(userId);
      state = AsyncValue.data(isEnabled);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> setEnabled(bool enabled, Plan currentPlan) async {
    final repo = ref.read(appBlockingRepositoryProvider);
    try {
      final success = await repo.setFullPhoneLock(
        userId: userId,
        enabled: enabled,
        currentPlan: currentPlan,
      );
      if (success) state = AsyncValue.data(enabled);
      return success;
    } catch (e) {
      return false;
    }
  }
}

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
    final currentPlan = subscription.activePlan;
    final maxAllowed = repo.getMaxAppsAllowed(currentPlan);
    final currentCount = blockedApps.length;
    final canAddMore = currentCount < maxAllowed;
    final isUnlimited = maxAllowed >= 999;
    final fullLockAsync = ref.watch(fullPhoneLockProvider(widget.userId));
    final isFullLockEnabled = fullLockAsync.whenData((v) => v).value ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header — changes based on full phone lock mode
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isFullLockEnabled ? 'Full Phone Lock - Allow Apps' : 'Block Apps During Prayer',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isFullLockEnabled
                        ? (isUnlimited ? '$currentCount apps allowed (Unlimited)' : '$currentCount / $maxAllowed apps allowed')
                        : (isUnlimited ? '$currentCount apps blocked (Unlimited)' : '$currentCount / $maxAllowed apps blocked'),
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                    ),
                  ),
                ],
              ),
              if (!isUnlimited)
                TextButton(
                  onPressed: () {
                    UpgradeDialog.show(
                      context: context,
                      featureName: isFullLockEnabled ? 'Unlimited Allow Apps' : 'Unlimited App Blocking',
                      description: isFullLockEnabled
                          ? 'Allow more apps to run during full phone lock with the Pro plan.'
                          : 'Block an unlimited number of apps to ensure complete focus during your prayers.',
                      requiredPlan: Plan.pro,
                    );
                  },
                  child: const Text('Upgrade', style: TextStyle(color: AppTheme.accentGold, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          const SizedBox(height: 24),

          // Add App Button — label changes based on mode
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: canAddMore
                  ? () => _navigateToAddApp(context, blockedApps.map((a) => a.packageName).toList())
                  : () {
                      UpgradeDialog.show(
                        context: context,
                        featureName: 'More Apps',
                        description: 'You have reached the limit of $maxAllowed apps on your current plan.',
                        requiredPlan: Plan.pro,
                      );
                    },
              icon: const Icon(Icons.add, size: 22),
              label: Text(
                isFullLockEnabled ? 'Add App to Allow' : 'Add App to Block',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: canAddMore ? AppTheme.accent : (isDark ? AppTheme.borderDark : AppTheme.borderLight),
                foregroundColor: canAddMore ? Colors.white : (isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
            ),
          ),
          const SizedBox(height: 32),

          // Pro Feature: Full Phone Lock
          _buildFullPhoneLockOption(repo, currentPlan, isDark),
          const SizedBox(height: 32),

          // Apps List — label changes based on mode
          Text(
            isFullLockEnabled ? 'Currently Allowed Apps' : 'Currently Blocked Apps',
            style: const TextStyle(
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
                      isFullLockEnabled ? Icons.phonelink_lock : Icons.app_blocking_outlined,
                      size: 64,
                      color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isFullLockEnabled ? 'No apps allowed yet' : 'No apps blocked yet',
                      style: TextStyle(
                        color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isFullLockEnabled
                          ? 'When full phone lock is enabled, all apps except those you add here will be blocked during prayer times.'
                          : 'Add distracting apps like social media or games to block them automatically during prayer times.',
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

  Widget _buildFullPhoneLockOption(AppBlockingRepository repo, Plan currentPlan, bool isDark) {
    final asyncState = ref.watch(fullPhoneLockProvider(widget.userId));
    
    return asyncState.when(
      data: (isEnabled) {
        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: isEnabled ? AppTheme.accent : (isDark ? AppTheme.borderDark : AppTheme.borderLight)),
            borderRadius: BorderRadius.circular(16),
            color: isEnabled ? AppTheme.accent.withAlpha(25) : (isDark ? AppTheme.cardDark : AppTheme.surfaceLight),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.phonelink_lock, size: 20, color: isEnabled ? AppTheme.accent : null),
                        const SizedBox(width: 8),
                        const Text(
                          'Full Phone Lock',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        if (currentPlan == Plan.free) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.accentGold,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Blocks all apps except those you explicitly allow. Perfect for total focus during prayers.',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: isEnabled,
                onChanged: (value) async {
                  if (currentPlan == Plan.free && value) {
                    UpgradeDialog.show(
                      context: context,
                      featureName: 'Full Phone Lock',
                      description: 'Lock your entire device during prayer time to eliminate all distractions.',
                      requiredPlan: Plan.pro,
                    );
                    return;
                  }
                  
                  final success = await ref.read(fullPhoneLockProvider(widget.userId).notifier).setEnabled(value, currentPlan);
                  if (mounted && success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(value ? 'Full phone lock enabled' : 'Full phone lock disabled'),
                        backgroundColor: AppTheme.success,
                      ),
                    );
                  }
                },
                activeColor: AppTheme.accent,
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox(height: 72, child: Center(child: CircularProgressIndicator(color: AppTheme.accent))),
      error: (_, __) => const SizedBox(),
    );
  }
}
