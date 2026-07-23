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
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          // ── Authentication (top) ───────────────────────
          if (isAnonymous)
            _settingsCard(cardBg, borderColor, [
              _navTile(
                icon: Icons.login_rounded,
                title: 'Sign In / Create Account',
                subtitle: 'Access your profile and save progress',
                onTap: () => context.push('/auth'),
                textColor: AppTheme.accent,
                subColor: subColor,
              ),
            ])
          else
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
            Divider(height: 1, color: borderColor.withAlpha(120), indent: 70),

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
            Divider(height: 1, color: borderColor.withAlpha(120), indent: 70),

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
              Divider(height: 1, color: borderColor.withAlpha(120), indent: 70),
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
            Divider(height: 1, color: borderColor.withAlpha(120), indent: 70),

            // (#76) Calculation Method — now persisted & propagated
            _calculationMethodTile(prefs, textColor, subColor, borderColor),
          ]),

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
                  return;
                }
                await prefs.setLockEnabled(v);
                setState(() {});
              },
              textColor: textColor,
              subColor: subColor,
            ),
            Divider(height: 1, color: borderColor.withAlpha(120), indent: 70),
            _navTile(
              icon: Icons.app_blocking_outlined,
              title: 'Manage Blocked Apps',
              subtitle: 'Select apps to block during prayers',
              onTap: () => context.push('/app-blocking'),
              textColor: textColor,
              subColor: subColor,
            ),
          ]),

          /*
          // ── Family ───────────────────────────────
          _sectionTitle('Family', textColor),
          _settingsCard(cardBg, borderColor, [
            _navTile(
              icon: Icons.family_restroom,
              title: 'Family Dashboard',
              subtitle: 'Manage your 4 family members',
              onTap: () => context.push('/family-dashboard'),
              textColor: textColor,
              subColor: subColor,
            ),
            Divider(height: 1, color: borderColor.withAlpha(120), indent: 70),
            _navTile(
              icon: Icons.key_outlined,
              title: 'Claim Family Account',
              subtitle: 'Login with credentials from family head',
              onTap: () => context.push('/family-login'),
              textColor: textColor,
              subColor: subColor,
            ),
          ]),
          */

          // ── About ──────────────────────────────────────
          _sectionTitle('About', textColor),
          _settingsCard(cardBg, borderColor, [
            // (#78) Privacy Policy — opens URL
            _navTile(
              icon: Icons.privacy_tip_outlined,
              title: 'Privacy Policy',
              subtitle: '',
              onTap: () => _openUrl('https://faaris.in/privacy'),
              textColor: textColor,
              subColor: subColor,
            ),
            Divider(height: 1, color: borderColor.withAlpha(120), indent: 70),
            _navTile(
              icon: Icons.description_outlined,
              title: 'Terms of Service',
              subtitle: '',
              onTap: () => _openUrl('https://faaris.in/terms'),
              textColor: textColor,
              subColor: subColor,
            ),
            Divider(height: 1, color: borderColor.withAlpha(120), indent: 70),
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

          // (#79) Sign Out button — only for signed-in users
          if (!isAnonymous)
            _settingsCard(cardBg, borderColor, [
              _navTile(
                icon: Icons.logout_rounded,
                title: 'Sign Out',
                subtitle: '',
                onTap: () => _showSignOutDialog(),
                textColor: AppTheme.error,
                subColor: subColor,
              ),
            ])
          else
            const SizedBox(height: 32),
            
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Widget _sectionTitle(String title, Color color) => Padding(
    padding: const EdgeInsets.only(left: 12, bottom: 10, top: 12),
    child: Text(
      title.toUpperCase(),
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: color.withAlpha(150),
        letterSpacing: 1.2,
      ),
    ),
  );

  Widget _settingsCard(Color bg, Color border, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 24),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: border.withAlpha(150)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withAlpha(10),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(children: children),
      ),
    ),
  );

  Widget _buildIcon(IconData icon, Color color) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Color textColor,
    required Color subColor,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    leading: _buildIcon(icon, AppTheme.accent),
    title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: textColor)),
    subtitle: subtitle.isNotEmpty ? Text(subtitle, style: TextStyle(fontSize: 13, color: subColor)) : null,
    trailing: Switch(
      value: value,
      onChanged: onChanged,
      activeColor: AppTheme.accent,
    ),
  );

  Widget _navTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    required Color textColor,
    required Color subColor,
    Widget? trailing,
  }) {
    final iconColor = textColor == AppTheme.error ? AppTheme.error : AppTheme.accent;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: _buildIcon(icon, iconColor),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: textColor)),
      subtitle: subtitle.isNotEmpty ? Text(subtitle, style: TextStyle(fontSize: 13, color: subColor)) : null,
      trailing: trailing ?? (onTap != null ? Icon(Icons.arrow_forward_ios_rounded, size: 16, color: subColor.withAlpha(150)) : null),
      onTap: onTap,
    );
  }

  /// (#76) Calculation Method dropdown — persisted and propagated to prayer API
  Widget _calculationMethodTile(AppPreferences prefs, Color textColor, Color subColor, Color borderColor) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final methods = {
      1: 'Hanafi',
      2: 'Shafi/Maliki/Hanbali',
      3: 'ISNA (North America)',
      4: 'MWL (Muslim World League)',
      5: 'Egypt',
    };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: _buildIcon(Icons.calculate_outlined, AppTheme.accent),
      title: Text('Calculation Method', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: textColor)),
      subtitle: Text(methods[prefs.calculationMethod] ?? 'Hanafi', style: TextStyle(fontSize: 13, color: subColor)),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.accent.withAlpha(20),
          borderRadius: BorderRadius.circular(12),
        ),
        child: PopupMenuButton<int>(
          initialValue: prefs.calculationMethod,
          offset: const Offset(0, 40),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Change', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.accent)),
              SizedBox(width: 4),
              Icon(Icons.arrow_drop_down_rounded, color: AppTheme.accent, size: 20),
            ],
          ),
          itemBuilder: (context) => methods.entries.map((e) => PopupMenuItem(
            value: e.key,
            child: Text(
              e.value, 
              style: TextStyle(
                color: prefs.calculationMethod == e.key ? AppTheme.accent : textColor, 
                fontWeight: prefs.calculationMethod == e.key ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              )
            ),
          )).toList(),
          onSelected: (v) async {
            await prefs.setCalculationMethod(v);
            ref.read(manualTimesVersionProvider.notifier).increment();
            setState(() {});
          },
        ),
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
