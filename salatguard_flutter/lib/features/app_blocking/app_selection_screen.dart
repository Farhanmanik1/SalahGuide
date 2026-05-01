import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:installed_apps/app_info.dart';
import '../../core/theme.dart';
import '../../data/models/subscription_models.dart';
import '../../data/repositories/app_blocking_repository.dart';
import '../../data/repositories/installed_apps_repository.dart';
import '../../domain/repositories/entitlements_repository.dart';
import '../paywall/upgrade_dialog.dart';

class AppSelectionScreen extends ConsumerStatefulWidget {
  final List<String> alreadyBlockedPackages;

  const AppSelectionScreen({
    Key? key,
    required this.alreadyBlockedPackages,
  }) : super(key: key);

  @override
  ConsumerState<AppSelectionScreen> createState() => _AppSelectionScreenState();
}

class _AppSelectionScreenState extends ConsumerState<AppSelectionScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  // (#22) Maintain local state to avoid async desync with parent list
  late Set<String> _selectedPackages;

  @override
  void initState() {
    super.initState();
    _selectedPackages = Set.from(widget.alreadyBlockedPackages);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSave() {
    Navigator.pop(context, _selectedPackages.toList());
  }

  @override
  Widget build(BuildContext context) {
    final installedAppsAsync = ref.watch(installedAppsProvider);
    final entitlementsAsync = ref.watch(entitlementsProvider);
    final appBlockingRepo = ref.watch(appBlockingRepositoryProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Apps to Block'),
        centerTitle: true,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _onSave,
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
      body: installedAppsAsync.when(
        data: (allApps) => entitlementsAsync.when(
          data: (entitlements) => _buildContent(
            context,
            allApps,
            entitlements.subscription.activePlan,
            appBlockingRepo,
            isDark,
          ),
          loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.accent)),
          error: (err, stack) => Center(child: Text('Error: $err')),
        ),
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.accent)),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    List<AppInfo> allApps,
    Plan currentPlan,
    AppBlockingRepository repo,
    bool isDark,
  ) {
    final maxAllowed = repo.getMaxAppsAllowed(currentPlan);
    final isUnlimited = maxAllowed >= 999;
    final canAddMore = _selectedPackages.length < maxAllowed;

    final filteredApps = _searchQuery.isEmpty
        ? allApps
        : allApps.where((app) {
            final name = app.name.toLowerCase();
            final pkg = app.packageName.toLowerCase();
            final q = _searchQuery.toLowerCase();
            return name.contains(q) || pkg.contains(q);
          }).toList();

    return Column(
      children: [
        // Info card
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.accent.withAlpha(25),
            border: Border.all(color: AppTheme.accent.withAlpha(51)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isUnlimited ? '${_selectedPackages.length} apps selected' : '${_selectedPackages.length} / $maxAllowed apps selected',
                style: const TextStyle(
                  color: AppTheme.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (!isUnlimited)
                GestureDetector(
                  onTap: () {
                    UpgradeDialog.show(
                      context: context,
                      featureName: 'Unlimited App Blocking',
                      description: 'Upgrade to PRO to block unlimited apps.',
                      requiredPlan: Plan.pro,
                    );
                  },
                  child: const Text('UPGRADE', style: TextStyle(color: AppTheme.accentGold, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
            ],
          ),
        ),

        // Search bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search apps...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
              ),
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
        ),
        const SizedBox(height: 16),

        // Apps list
        Expanded(
          child: filteredApps.isEmpty
              ? Center(
                  child: Text(
                    'No apps found',
                    style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                  ),
                )
              : ListView.builder(
                  itemCount: filteredApps.length,
                  itemBuilder: (context, index) {
                    final app = filteredApps[index];
                    final packageName = app.packageName;
                    if (packageName.isEmpty) return const SizedBox.shrink();

                    final isSelected = _selectedPackages.contains(packageName);
                    
                    final displayName = app.name.isNotEmpty 
                        ? app.name 
                        : InstalledAppsRepository.parseAppName(packageName);

                    return ListTile(
                      // (#26) Show real app icon instead of generic icon
                      leading: app.icon != null
                          ? Image.memory(Uint8List.fromList(app.icon!), width: 40, height: 40)
                          : Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.apps, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                            ),
                      title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.w500)),
                      subtitle: Text(
                        packageName,
                        style: TextStyle(fontSize: 12, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                      ),
                      trailing: Checkbox(
                        value: isSelected,
                        activeColor: AppTheme.accent,
                        onChanged: (bool? checked) {
                          if (checked == true) {
                            if (!canAddMore && !isSelected) {
                              UpgradeDialog.show(
                                context: context,
                                featureName: 'Block more apps',
                                description: 'You have reached the limit of $maxAllowed apps on your current plan.',
                                requiredPlan: Plan.pro,
                              );
                              return;
                            }
                            setState(() => _selectedPackages.add(packageName));
                          } else {
                            setState(() => _selectedPackages.remove(packageName));
                          }
                        },
                      ),
                      onTap: () {
                        if (!isSelected) {
                          if (!canAddMore) {
                            UpgradeDialog.show(
                              context: context,
                              featureName: 'Block more apps',
                              description: 'You have reached the limit of $maxAllowed apps on your current plan.',
                              requiredPlan: Plan.pro,
                            );
                            return;
                          }
                          setState(() => _selectedPackages.add(packageName));
                        } else {
                          setState(() => _selectedPackages.remove(packageName));
                        }
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
