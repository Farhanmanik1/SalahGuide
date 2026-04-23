import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/local/preferences.dart';
import '../../core/theme.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPreferencesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionHeader('Prayer Times'),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              SwitchListTile(
                title: const Text('Use Manual Prayer Times'),
                subtitle: const Text('Override GPS-based times'),
                value: prefs.useManualTimes,
                activeColor: AppTheme.primaryDark,
                onChanged: (v) => prefs.setUseManualTimes(v),
              ),
              if (prefs.useManualTimes)
                ListTile(
                  leading: const Icon(Icons.edit, color: AppTheme.primaryDark),
                  title: const Text('Edit Manual Times'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: () => context.push('/settings/manual-times'),
                ),
            ]),
          ),
          const SizedBox(height: 16),
          _SectionHeader('App Lock'),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: SwitchListTile(
              title: const Text('Enable Prayer Lock'),
              subtitle: const Text('Lock distracting apps during prayer times (Android only)'),
              value: prefs.lockEnabled,
              activeColor: AppTheme.primaryDark,
              onChanged: (v) => prefs.setLockEnabled(v),
            ),
          ),
          const SizedBox(height: 16),
          _SectionHeader('Quran Reader'),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              leading: const Icon(Icons.format_size, color: AppTheme.primaryDark),
              title: const Text('Font Size'),
              subtitle: Text('Current: ${prefs.quranFontSize.toInt()}sp'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed: prefs.quranFontSize > 14
                      ? () => prefs.saveQuranFontSize(prefs.quranFontSize - 2) : null,
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: prefs.quranFontSize < 36
                      ? () => prefs.saveQuranFontSize(prefs.quranFontSize + 2) : null,
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          _SectionHeader('About'),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('SalatGuard', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text('Version 1.0.0'),
                SizedBox(height: 8),
                Text('Quran Translation: Ahmed Raza Khan (Kanzul Iman)'),
                Text('Prayer Times: AlAdhan API'),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: const TextStyle(
        fontWeight: FontWeight.bold, fontSize: 13,
        color: AppTheme.primaryDark, letterSpacing: 0.5)),
  );
}
