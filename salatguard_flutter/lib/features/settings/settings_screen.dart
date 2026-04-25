import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../data/local/preferences.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late bool _useManual, _lockEnabled, _darkMode;
  late double _fontSize;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(appPreferencesProvider);
    _useManual   = prefs.useManualTimes;
    _lockEnabled = prefs.lockEnabled;
    _darkMode    = prefs.darkMode;
    _fontSize    = prefs.quranFontSize;
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.read(appPreferencesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          // ── Prayer Lock Hero ────────────────────────────────────────────
          _lockHero(isDark, prefs),
          const SizedBox(height: 20),

          // ── Appearance ──────────────────────────────────────────────────
          _sectionLabel('Appearance', isDark),
          const SizedBox(height: 8),
          _SettingsCard(isDark: isDark, children: [
            _SwitchRow(
              icon: Icons.dark_mode_rounded,
              iconColor: const Color(0xFF818CF8),
              label: 'Dark Mode',
              subtitle: 'Deep emerald dark theme',
              value: _darkMode,
              isDark: isDark,
              onChanged: (v) {
                setState(() => _darkMode = v);
                prefs.setDarkMode(v);
                ref.invalidate(themeModeProvider);
              },
            ),
          ]),
          const SizedBox(height: 20),

          // ── Prayer Times ────────────────────────────────────────────────
          _sectionLabel('Prayer Times', isDark),
          const SizedBox(height: 8),
          _SettingsCard(isDark: isDark, children: [
            _SwitchRow(
              icon: Icons.edit_calendar_rounded,
              iconColor: const Color(0xFF34D399),
              label: 'Manual Prayer Times',
              subtitle: 'Override GPS-based times',
              value: _useManual,
              isDark: isDark,
              onChanged: (v) {
                setState(() => _useManual = v);
                prefs.setUseManualTimes(v);
              },
            ),
            if (_useManual) ...[
              Divider(color: isDark ? AppTheme.borderDark : AppTheme.borderLight, height: 1),
              _TapRow(
                icon: Icons.access_time_rounded,
                iconColor: AppTheme.gold,
                label: 'Edit Prayer Times',
                subtitle: 'Set Fajr, Dhuhr, Asr, Maghrib, Isha',
                isDark: isDark,
                onTap: () => context.push('/settings/manual-times'),
              ),
            ],
          ]),
          const SizedBox(height: 20),

          // ── Quran Reader ────────────────────────────────────────────────
          _sectionLabel('Quran Reader', isDark),
          const SizedBox(height: 8),
          _SettingsCard(isDark: isDark, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.format_size_rounded, color: Color(0xFF10B981), size: 18),
                  ),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Font Size', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    Text('Quran Arabic text size', style: TextStyle(fontSize: 11, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
                  ]),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.gold.withOpacity(0.3))),
                    child: Text('${_fontSize.toInt()} sp', style: const TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                ]),
                const SizedBox(height: 14),
                Slider(
                  value: _fontSize,
                  min: 14, max: 36, divisions: 11,
                  activeColor: AppTheme.gold,
                  inactiveColor: isDark ? AppTheme.borderDark : AppTheme.borderLight,
                  onChanged: (v) {
                    setState(() => _fontSize = v);
                    prefs.saveQuranFontSize(v);
                  },
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.bgDark : AppTheme.cardLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
                  ),
                  child: Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: _fontSize, height: 1.6)),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 20),

          // ── About ───────────────────────────────────────────────────────
          _sectionLabel('About', isDark),
          const SizedBox(height: 8),
          _SettingsCard(isDark: isDark, children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Row(children: [
                  const Text('🕌', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('SalatGuard', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                    Text('Version 1.0.0', style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight, fontSize: 12)),
                  ]),
                ]),
                Divider(color: isDark ? AppTheme.borderDark : AppTheme.borderLight, height: 24),
                _AboutItem(Icons.translate_rounded, 'Quran Translation', 'Ahmed Raza Khan — Kanzul Iman', isDark),
                const SizedBox(height: 10),
                _AboutItem(Icons.schedule_rounded, 'Prayer Times', 'AlAdhan API (GPS-based)', isDark),
                const SizedBox(height: 10),
                _AboutItem(Icons.menu_book_rounded, 'Hadiths', 'Hadeeth Encyclopedia', isDark),
              ]),
            ),
          ]),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _lockHero(bool isDark, AppPreferences prefs) => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: _lockEnabled
            ? [const Color(0xFF14532D), const Color(0xFF166534)]
            : [const Color(0xFF1F2937), const Color(0xFF374151)],
      ),
      borderRadius: BorderRadius.circular(22),
      boxShadow: [BoxShadow(
        color: (_lockEnabled ? AppTheme.primaryDark : Colors.grey).withOpacity(0.3),
        blurRadius: 16, offset: const Offset(0, 6),
      )],
    ),
    padding: const EdgeInsets.all(20),
    child: Row(children: [
      Text(_lockEnabled ? '🛡️' : '🔓', style: const TextStyle(fontSize: 40)),
      const SizedBox(width: 16),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Prayer Lock', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
        const SizedBox(height: 2),
        Text(
          _lockEnabled ? 'Blocking apps during prayer times' : 'Apps are not being blocked',
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
        ),
      ])),
      Switch(
        value: _lockEnabled,
        onChanged: (v) { setState(() => _lockEnabled = v); prefs.setLockEnabled(v); },
        activeColor: AppTheme.gold,
        activeTrackColor: AppTheme.gold.withOpacity(0.3),
      ),
    ]),
  );

  Widget _sectionLabel(String text, bool isDark) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.5,
      color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
    ),
  );
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  final bool isDark;
  const _SettingsCard({required this.children, required this.isDark});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
    ),
    child: Column(children: children),
  );
}

class _SwitchRow extends StatelessWidget {
  final IconData icon; final Color iconColor; final String label, subtitle;
  final bool value, isDark; final ValueChanged<bool> onChanged;
  const _SwitchRow({required this.icon, required this.iconColor, required this.label,
    required this.subtitle, required this.value, required this.isDark, required this.onChanged});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(children: [
      Container(
        width: 36, height: 36,
        decoration: BoxDecoration(color: iconColor.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        Text(subtitle, style: TextStyle(fontSize: 11, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
      ])),
      Switch(value: value, onChanged: onChanged),
    ]),
  );
}

class _TapRow extends StatelessWidget {
  final IconData icon; final Color iconColor; final String label, subtitle;
  final bool isDark; final VoidCallback onTap;
  const _TapRow({required this.icon, required this.iconColor, required this.label,
    required this.subtitle, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: iconColor.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          Text(subtitle, style: TextStyle(fontSize: 11, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
        ])),
        Icon(Icons.arrow_forward_ios_rounded, size: 13, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
      ]),
    ),
  );
}

class _AboutItem extends StatelessWidget {
  final IconData icon; final String label, value; final bool isDark;
  const _AboutItem(this.icon, this.label, this.value, this.isDark);

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Icon(icon, size: 16, color: AppTheme.gold),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontSize: 11, color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight, fontWeight: FontWeight.w600)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
    ])),
  ]);
}
