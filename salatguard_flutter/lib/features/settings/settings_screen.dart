import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/local/preferences.dart';
import '../../core/theme.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late bool _useManual;
  late bool _lockEnabled;
  late double _fontSize;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(appPreferencesProvider);
    _useManual = prefs.useManualTimes;
    _lockEnabled = prefs.lockEnabled;
    _fontSize = prefs.quranFontSize;
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.read(appPreferencesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          // ── Prayer Times ────────────────────────────────────────────────
          _SectionHeader('Prayer Times'),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              SwitchListTile(
                title: const Text('Use Manual Prayer Times'),
                subtitle: const Text('Override GPS-based times with your own'),
                value: _useManual,
                activeTrackColor: AppTheme.primaryDark,
                onChanged: (v) {
                  setState(() => _useManual = v);
                  prefs.setUseManualTimes(v);
                },
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 250),
                crossFadeState: _useManual
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: const SizedBox.shrink(),
                secondChild: Column(children: [
                  const Divider(height: 0, indent: 16, endIndent: 16),
                  ListTile(
                    leading: Container(
                      width: 38, height: 38,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryDark.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.edit_calendar,
                          color: AppTheme.primaryDark, size: 20),
                    ),
                    title: const Text('Edit Manual Times',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('Set Fajr, Dhuhr, Asr, Maghrib, Isha'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                    onTap: () => context.push('/settings/manual-times'),
                  ),
                ]),
              ),
            ]),
          ),

          const SizedBox(height: 16),

          // ── Spiritual Lock ──────────────────────────────────────────────
          _SectionHeader('Spiritual Lock'),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: SwitchListTile(
              title: const Text('Enable Prayer Lock'),
              subtitle: const Text(
                  'Block distracting apps during prayer times (Android only)'),
              value: _lockEnabled,
              activeTrackColor: AppTheme.primaryDark,
              onChanged: (v) {
                setState(() => _lockEnabled = v);
                prefs.setLockEnabled(v);
              },
            ),
          ),

          const SizedBox(height: 16),

          // ── Quran Reader ────────────────────────────────────────────────
          _SectionHeader('Quran Reader'),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Row(children: [
                    Icon(Icons.format_size, color: AppTheme.primaryDark),
                    SizedBox(width: 12),
                    Text('Font Size',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  ]),
                  Row(children: [
                    _CircleBtn(
                      icon: Icons.remove,
                      enabled: _fontSize > 14,
                      onTap: () {
                        final nv = _fontSize - 2;
                        setState(() => _fontSize = nv);
                        prefs.saveQuranFontSize(nv);
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('${_fontSize.toInt()} sp',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryDark)),
                    ),
                    _CircleBtn(
                      icon: Icons.add,
                      enabled: _fontSize < 36,
                      onTap: () {
                        final nv = _fontSize + 2;
                        setState(() => _fontSize = nv);
                        prefs.saveQuranFontSize(nv);
                      },
                    ),
                  ]),
                ]),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryDark.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: _fontSize, height: 1.6),
                  ),
                ),
              ]),
            ),
          ),

          const SizedBox(height: 16),

          // ── About ───────────────────────────────────────────────────────
          _SectionHeader('About'),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Text('🕌 ', style: TextStyle(fontSize: 22)),
                  Text('SalatGuard',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ]),
                const SizedBox(height: 4),
                const Text('Version 1.0.0',
                    style: TextStyle(color: Colors.grey, fontSize: 13)),
                const Divider(height: 20),
                _AboutRow(Icons.translate, 'Quran Translation',
                    'Ahmed Raza Khan — Kanzul Iman'),
                const SizedBox(height: 8),
                _AboutRow(Icons.schedule, 'Prayer Times',
                    'AlAdhan API (GPS-based)'),
                const SizedBox(height: 8),
                _AboutRow(Icons.book, 'Hadiths',
                    'Hadeeth Encyclopedia'),
              ]),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ── Small reusable widgets ───────────────────────────────────────────────────

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  const _CircleBtn(
      {required this.icon, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: enabled ? AppTheme.primaryDark : Colors.grey.shade200,
          ),
          child: Icon(icon,
              color: enabled ? Colors.white : Colors.grey, size: 18),
        ),
      );
}

class _AboutRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _AboutRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppTheme.primaryDark),
          const SizedBox(width: 8),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
            Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w500, fontSize: 13)),
          ])),
        ],
      );
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppTheme.primaryDark,
                letterSpacing: 0.5)),
      );
}
