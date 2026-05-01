import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../core/theme.dart';
import '../../data/local/preferences.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/prayer_repository.dart';
import '../../domain/repositories/entitlements_repository.dart';
import '../../services/monetization_manager.dart';
import '../../data/repositories/user_repository.dart';
import '../../data/models/subscription_models.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  /// (#81) Read version dynamically from package info
  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _appVersion = '${info.version} (${info.buildNumber})');
    } catch (_) {
      if (mounted) setState(() => _appVersion = '1.0.0');
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);
    final authState = ref.watch(authStateProvider);
    final user = authState.value;
    final isAnonymous = user?.isAnonymous ?? true;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppTheme.textDark : AppTheme.textLight;
    final subColor = isDark ? AppTheme.textSubDark : AppTheme.textSubLight;
    final cardBg = isDark ? AppTheme.cardDark : AppTheme.surfaceLight;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // ── Authentication (top) ───────────────────────
          if (isAnonymous)
            Column(
              children: [
                _settingsCard(cardBg, borderColor, [
                  _navTile(
                    icon: Icons.login_rounded,
                    title: 'Sign In / Create Account',
                    subtitle: 'Access your profile and save progress',
                    onTap: () => context.push('/auth'),
                    textColor: AppTheme.accent,
                    subColor: subColor,
                  ),
                ]),
                const SizedBox(height: 16),
              ],
            )
          else
            Column(
              children: [
                _settingsCard(cardBg, borderColor, [
                  _navTile(
                    icon: Icons.account_circle_outlined,
                    title: user?.email ?? 'Account',
                    subtitle: 'Signed in',
                    onTap: null,
                    textColor: textColor,
                    subColor: subColor,
                  ),
                ]),
                const SizedBox(height: 16),
              ],
            ),

          // ── Appearance ──────────────────────────────────
          _sectionTitle('Appearance', textColor),
          _settingsCard(cardBg, borderColor, [
            _switchTile(
              icon: Icons.dark_mode_outlined,
              title: 'Dark Mode',
              subtitle: isDark ? 'On' : 'Off',
              value: prefs.darkMode,
              onChanged: (v) async {
                await ref.read(themeModeProvider.notifier).toggle();
              },
              textColor: textColor,
              subColor: subColor,
            ),
          ]),
          const SizedBox(height: 16),

          // ── Prayer Settings ─────────────────────────────
          _sectionTitle('Prayer Settings', textColor),
          _settingsCard(cardBg, borderColor, [
            // (#74) Prayer Reminders — now persisted
            _switchTile(
              icon: Icons.notifications_outlined,
              title: 'Prayer Reminders',
              subtitle: prefs.prayerReminders ? 'Enabled' : 'Disabled',
              value: prefs.prayerReminders,
              onChanged: (v) async {
                await prefs.setPrayerReminders(v);
                setState(() {});
              },
              textColor: textColor,
              subColor: subColor,
            ),
            Divider(height: 1, color: borderColor),

            // (#75) Vibration — now persisted
            _switchTile(
              icon: Icons.vibration,
              title: 'Vibration',
              subtitle: prefs.vibrationEnabled ? 'Enabled' : 'Disabled',
              value: prefs.vibrationEnabled,
              onChanged: (v) async {
                await prefs.setVibrationEnabled(v);
                setState(() {});
              },
              textColor: textColor,
              subColor: subColor,
            ),
            Divider(height: 1, color: borderColor),

            // (#82) Manual Times toggle
            _switchTile(
              icon: Icons.edit_calendar_outlined,
              title: 'Use Manual Times',
              subtitle: prefs.useManualTimes ? 'Manual' : 'GPS-based',
              value: prefs.useManualTimes,
              onChanged: (v) async {
                await prefs.setUseManualTimes(v);
                ref.read(manualTimesVersionProvider.notifier).increment();
                setState(() {});
              },
              textColor: textColor,
              subColor: subColor,
            ),
            if (prefs.useManualTimes) ...[
              Divider(height: 1, color: borderColor),
              // (#77) Prayer Times — now navigates to manual times screen
              _navTile(
                icon: Icons.access_time_outlined,
                title: 'Set Prayer Times',
                subtitle: 'Customize prayer times manually',
                onTap: () => context.push('/manual-times'),
                textColor: textColor,
                subColor: subColor,
              ),
            ],
            Divider(height: 1, color: borderColor),

            // (#76) Calculation Method — now persisted & propagated
            _calculationMethodTile(prefs, textColor, subColor, borderColor),
          ]),
          const SizedBox(height: 16),

          // ── Protection ─────────────────────────────────
          _sectionTitle('Protection', textColor),
          _settingsCard(cardBg, borderColor, [
            _switchTile(
              icon: Icons.lock_outline_rounded,
              title: 'Prayer Lock',
              subtitle: prefs.lockEnabled ? 'Active' : 'Disabled',
              value: prefs.lockEnabled,
              onChanged: (v) async {
                final entitlements = ref.read(entitlementsProvider).value;
                if (entitlements != null && !entitlements.canUseFullPhoneLock()) {
                  // Paywall interception
                  ref.read(monetizationManagerProvider).forceShowPromoOrPaywall(context);
                  return;
                }
                await prefs.setLockEnabled(v);
                setState(() {});
              },
              textColor: textColor,
              subColor: subColor,
            ),
            Divider(height: 1, color: borderColor),
            _navTile(
              icon: Icons.app_blocking_outlined,
              title: 'Manage Blocked Apps',
              subtitle: 'Select apps to block during prayers',
              onTap: () => context.push('/app-blocking'),
              textColor: textColor,
              subColor: subColor,
            ),
          ]),
          const SizedBox(height: 16),

          // ── Subscription ───────────────────────────────
          _sectionTitle('Subscription', textColor),
          _settingsCard(cardBg, borderColor, [
            // (#80) Upgrade entry point
            _navTile(
              icon: Icons.workspace_premium_outlined,
              title: 'Manage Subscription',
              subtitle: 'Upgrade to Pro or Family',
              onTap: () => context.push('/paywall'),
              textColor: textColor,
              subColor: subColor,
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withAlpha(25),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('PRO', style: TextStyle(color: AppTheme.accent, fontWeight: FontWeight.w700, fontSize: 11)),
              ),
            ),
            
            // Family Plan Actions
            Consumer(
              builder: (context, ref, _) {
                final subAsync = ref.watch(userSubscriptionProvider);
                final plan = subAsync.value?.activePlan ?? Plan.free;

                if (plan == Plan.family) {
                  return Column(
                    children: [
                      Divider(height: 1, color: borderColor),
                      _navTile(
                        icon: Icons.family_restroom,
                        title: 'Family Dashboard',
                        subtitle: 'Manage your 4 family members',
                        onTap: () => context.push('/family-dashboard'),
                        textColor: textColor,
                        subColor: subColor,
                      ),
                    ],
                  );
                } else if (plan == Plan.free) {
                  return Column(
                    children: [
                      Divider(height: 1, color: borderColor),
                      _navTile(
                        icon: Icons.key_outlined,
                        title: 'Claim Family Account',
                        subtitle: 'Login with credentials from family head',
                        onTap: () => context.push('/family-login'),
                        textColor: textColor,
                        subColor: subColor,
                      ),
                    ],
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ]),
          const SizedBox(height: 16),

          // ── About ──────────────────────────────────────
          _sectionTitle('About', textColor),
          _settingsCard(cardBg, borderColor, [
            // (#78) Privacy Policy — opens URL
            _navTile(
              icon: Icons.privacy_tip_outlined,
              title: 'Privacy Policy',
              subtitle: '',
              onTap: () => _openUrl('https://salahguide.app/privacy'),
              textColor: textColor,
              subColor: subColor,
            ),
            Divider(height: 1, color: borderColor),
            _navTile(
              icon: Icons.description_outlined,
              title: 'Terms of Service',
              subtitle: '',
              onTap: () => _openUrl('https://salahguide.app/terms'),
              textColor: textColor,
              subColor: subColor,
            ),
            Divider(height: 1, color: borderColor),
            // (#81) Dynamic version
            _navTile(
              icon: Icons.info_outline,
              title: 'App Version',
              subtitle: _appVersion,
              onTap: null,
              textColor: textColor,
              subColor: subColor,
            ),
          ]),
          const SizedBox(height: 16),

          // (#79) Sign Out button — only for signed-in users
          if (!isAnonymous)
            Column(
              children: [
                _settingsCard(cardBg, borderColor, [
                  _navTile(
                    icon: Icons.logout_rounded,
                    title: 'Sign Out',
                    subtitle: '',
                    onTap: () => _showSignOutDialog(),
                    textColor: AppTheme.error,
                    subColor: subColor,
                  ),
                ]),
                const SizedBox(height: 32),
              ],
            )
          else
            const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Widget _sectionTitle(String title, Color color) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8, top: 8),
    child: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.5)),
  );

  Widget _settingsCard(Color bg, Color border, List<Widget> children) => Container(
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: border),
    ),
    child: Column(children: children),
  );

  Widget _switchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Color textColor,
    required Color subColor,
  }) => ListTile(
    leading: Icon(icon, color: AppTheme.accent, size: 22),
    title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: textColor)),
    subtitle: subtitle.isNotEmpty ? Text(subtitle, style: TextStyle(fontSize: 12, color: subColor)) : null,
    trailing: Switch(value: value, onChanged: onChanged),
  );

  Widget _navTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    required Color textColor,
    required Color subColor,
    Widget? trailing,
  }) => ListTile(
    leading: Icon(icon, color: textColor == AppTheme.error ? AppTheme.error : AppTheme.accent, size: 22),
    title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: textColor)),
    subtitle: subtitle.isNotEmpty ? Text(subtitle, style: TextStyle(fontSize: 12, color: subColor)) : null,
    trailing: trailing ?? (onTap != null ? Icon(Icons.chevron_right, color: subColor) : null),
    onTap: onTap,
  );

  /// (#76) Calculation Method dropdown — persisted and propagated to prayer API
  Widget _calculationMethodTile(AppPreferences prefs, Color textColor, Color subColor, Color borderColor) {
    final methods = {
      1: 'Hanafi',
      2: 'Shafi/Maliki/Hanbali',
      3: 'ISNA (North America)',
      4: 'MWL (Muslim World League)',
      5: 'Egypt',
    };
    return ListTile(
      leading: const Icon(Icons.calculate_outlined, color: AppTheme.accent, size: 22),
      title: Text('Calculation Method', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: textColor)),
      subtitle: Text(methods[prefs.calculationMethod] ?? 'Hanafi', style: TextStyle(fontSize: 12, color: subColor)),
      trailing: DropdownButton<int>(
        value: prefs.calculationMethod,
        underline: const SizedBox(),
        items: methods.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, style: const TextStyle(fontSize: 13)))).toList(),
        onChanged: (v) async {
          if (v != null) {
            await prefs.setCalculationMethod(v);
            ref.read(manualTimesVersionProvider.notifier).increment();
            setState(() {});
          }
        },
      ),
    );
  }

  /// (#78) Open URL
  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $url'), backgroundColor: AppTheme.error),
      );
    }
  }

  /// (#79) Sign out with confirmation
  Future<void> _showSignOutDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out? Your local data will be cleared.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authRepositoryProvider).signOut();
      if (mounted) context.go('/auth');
    }
  }
}
