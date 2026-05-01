import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:installed_apps/app_info.dart';
import '../../core/theme.dart';
import '../../data/repositories/installed_apps_repository.dart';
import '../../data/repositories/app_blocking_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../data/models/subscription_models.dart';

class OnboardingAppBlockingStep extends ConsumerStatefulWidget {
  final String userId;
  final Plan currentPlan;
  final VoidCallback onComplete;

  const OnboardingAppBlockingStep({
    required this.userId,
    required this.currentPlan,
    required this.onComplete,
    Key? key,
  }) : super(key: key);

  @override
  ConsumerState<OnboardingAppBlockingStep> createState() => _OnboardingAppBlockingStepState();
}

class _OnboardingAppBlockingStepState extends ConsumerState<OnboardingAppBlockingStep> {
  Set<String> _selectedApps = {};
  bool _isSaving = false;

  int _getMaxApps() {
    switch (widget.currentPlan) {
      case Plan.free:
        return 2;
      case Plan.pro:
      case Plan.family:
        return 999;
    }
  }

  @override
  void initState() {
    super.initState();
    // Bust the installed apps cache so a stale empty list is never shown.
    // This runs after the first frame so the provider is accessible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(installedAppsRepositoryProvider).clearCache();
        ref.invalidate(installedAppsProvider);
        debugPrint('[OnboardingAppBlocking] Cache busted — reloading app list');
      }
    });
  }

  Future<void> _handleSave() async {
    if (_selectedApps.isEmpty) {
      debugPrint('[OnboardingAppBlocking] No apps selected, skipping save');
      widget.onComplete();
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Fix 2: Always resolve userId fresh in case widget.userId is empty/stale
      String userId = widget.userId;
      if (userId.isEmpty) {
        debugPrint('[OnboardingAppBlocking] userId is empty — resolving from userIdProvider');
        userId = await ref.read(userIdProvider.future);
        debugPrint('[OnboardingAppBlocking] Resolved userId: $userId');
      }

      if (userId.isEmpty) {
        debugPrint('[OnboardingAppBlocking] ERROR: userId still empty after resolution — cannot save');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not save: user account not ready. Please try again.'),
              backgroundColor: AppTheme.error,
            ),
          );
        }
        return;
      }

      debugPrint('[OnboardingAppBlocking] ═══════════════════════════════════════════');
      debugPrint('[OnboardingAppBlocking] SAVING ${_selectedApps.length} APPS FOR USERID: $userId');
      debugPrint('[OnboardingAppBlocking] Current Plan: ${widget.currentPlan}');
      debugPrint('[OnboardingAppBlocking] ═══════════════════════════════════════════');

      final repo = ref.read(appBlockingRepositoryProvider);
      final installedRepo = ref.read(installedAppsRepositoryProvider);

      int successCount = 0;
      for (final packageName in _selectedApps) {
        try {
          final appInfo = installedRepo.getAppByPackage(packageName);
          String appName = InstalledAppsRepository.parseAppName(packageName);
          if (appInfo != null && appInfo.name.isNotEmpty) {
            appName = appInfo.name;
          }

          debugPrint('[OnboardingAppBlocking] ▶ Adding app: $appName ($packageName)');
          final success = await repo.addBlockedApp(
            userId: userId,
            packageName: packageName,
            appName: appName,
            currentPlan: widget.currentPlan,
          );
          if (success) {
            successCount++;
            debugPrint('[OnboardingAppBlocking] ✓ Successfully added: $appName');
          } else {
            debugPrint('[OnboardingAppBlocking] ✗ Failed to add: $appName (limit reached or already exists)');
          }
        } catch (e) {
          debugPrint('[OnboardingAppBlocking] ✗ Error adding $packageName: $e');
        }
      }

      debugPrint('[OnboardingAppBlocking] RESULT: Saved $successCount/${_selectedApps.length} apps');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved $successCount app${successCount != 1 ? 's' : ''} to blocking list'),
            backgroundColor: AppTheme.success,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      // Brief pause for Firestore to propagate before navigating
      await Future.delayed(const Duration(milliseconds: 500));
      widget.onComplete();
    } catch (e) {
      debugPrint('[OnboardingAppBlocking] ✗ UNEXPECTED ERROR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving apps: $e'), backgroundColor: AppTheme.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final installedAppsAsync = ref.watch(installedAppsProvider);
    final maxApps = _getMaxApps();

    return Scaffold(
      backgroundColor: isDark ? AppTheme.bgDark : AppTheme.bgLight,
      appBar: AppBar(
        leading: const SizedBox(),
        title: const Text('Block Apps During Prayer'),
        centerTitle: true,
      ),
      body: installedAppsAsync.when(
        loading: () => const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppTheme.accent),
              SizedBox(height: 16),
              Text('Loading your apps...', style: TextStyle(fontSize: 14)),
            ],
          ),
        ),
        error: (err, st) {
          debugPrint('[OnboardingAppBlocking] installedAppsProvider error: $err');
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 48, color: AppTheme.error),
                const SizedBox(height: 16),
                const Text('Failed to load apps'),
                const SizedBox(height: 8),
                Text('$err', style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    ref.read(installedAppsRepositoryProvider).clearCache();
                    ref.invalidate(installedAppsProvider);
                  },
                  child: const Text('Retry'),
                ),
                const SizedBox(height: 12),
                TextButton(onPressed: widget.onComplete, child: const Text('Skip')),
              ],
            ),
          );
        },
        data: (apps) {
          if (apps.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.search_off, size: 48),
                  const SizedBox(height: 16),
                  const Text('No apps found', style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 8),
                  const Text(
                    'This may be a permissions issue.',
                    style: TextStyle(fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      ref.read(installedAppsRepositoryProvider).clearCache();
                      ref.invalidate(installedAppsProvider);
                    },
                    child: const Text('Retry'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(onPressed: widget.onComplete, child: const Text('Skip for now')),
                ],
              ),
            );
          }

          final isFreePlan = widget.currentPlan == Plan.free;
          final canAddMore = _selectedApps.length < maxApps;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Which apps distract you?',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.textDark : AppTheme.textLight,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isFreePlan
                          ? 'Select up to $maxApps apps to block during prayer times'
                          : 'Select apps to block during prayer times',
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                      ),
                    ),
                    if (_selectedApps.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isFreePlan
                              ? '${_selectedApps.length} / $maxApps selected'
                              : '${_selectedApps.length} selected',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.accent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: apps.length,
                  itemBuilder: (ctx, idx) {
                    final app = apps[idx];
                    final isSelected = _selectedApps.contains(app.packageName);
                    final isDisabled = !canAddMore && !isSelected;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.accent.withAlpha(20)
                              : (isDark ? AppTheme.cardDark : AppTheme.surfaceLight),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.accent
                                : (isDark ? AppTheme.borderDark : AppTheme.borderLight),
                          ),
                        ),
                        child: Opacity(
                          opacity: isDisabled ? 0.45 : 1.0,
                          child: ListTile(
                            enabled: !isDisabled,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                            leading: _LazyAppIcon(packageName: app.packageName),
                            title: Text(
                              app.name.isNotEmpty ? app.name : InstalledAppsRepository.parseAppName(app.packageName),
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                            ),
                            subtitle: Text(
                              app.packageName,
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                              ),
                            ),
                            trailing: Checkbox(
                              value: isSelected,
                              activeColor: AppTheme.accent,
                              onChanged: isDisabled
                                  ? null
                                  : (v) {
                                      setState(() {
                                        if (v == true) {
                                          _selectedApps.add(app.packageName);
                                        } else {
                                          _selectedApps.remove(app.packageName);
                                        }
                                      });
                                    },
                            ),
                            onTap: isDisabled
                                ? null
                                : () {
                                    setState(() {
                                      if (isSelected) {
                                        _selectedApps.remove(app.packageName);
                                      } else {
                                        _selectedApps.add(app.packageName);
                                      }
                                    });
                                  },
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton(
                      onPressed: _isSaving ? null : _handleSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(
                              _selectedApps.isEmpty ? 'Skip' : 'Save & Continue',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                    ),
                    if (_selectedApps.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton(
                          onPressed: widget.onComplete,
                          child: Text(
                            'Skip for now',
                            style: TextStyle(
                              color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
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

/// Loads and displays an app icon lazily — the list renders immediately
/// while icons populate in the background one by one.
class _LazyAppIcon extends ConsumerWidget {
  final String packageName;
  const _LazyAppIcon({required this.packageName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(installedAppsRepositoryProvider);
    return FutureBuilder<AppInfo?>(
      future: repo.getAppIcon(packageName),
      builder: (context, snapshot) {
        if (snapshot.hasData &&
            snapshot.data?.icon != null &&
            snapshot.data!.icon!.isNotEmpty) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              Uint8List.fromList(snapshot.data!.icon!),
              width: 40,
              height: 40,
              fit: BoxFit.cover,
            ),
          );
        }
        // Placeholder while icon loads
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.accent.withAlpha(25),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.apps, color: AppTheme.accent, size: 22),
        );
      },
    );
  }
}
