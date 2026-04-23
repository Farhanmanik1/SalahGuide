import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';

const _names = [
  ('الرَّحْمَٰنُ', 'Ar-Rahman', 'The Most Gracious'),
  ('الرَّحِيمُ', 'Ar-Rahim', 'The Most Merciful'),
  ('الْمَلِكُ', 'Al-Malik', 'The King'),
  ('الْقُدُّوسُ', 'Al-Quddus', 'The Most Sacred'),
  ('السَّلَامُ', 'As-Salam', 'The Source of Peace'),
  ('الْمُؤْمِنُ', 'Al-Mumin', 'The Guardian of Faith'),
  ('الْمُهَيْمِنُ', 'Al-Muhaymin', 'The Protector'),
  ('الْعَزِيزُ', 'Al-Aziz', 'The Mighty'),
  ('الْجَبَّارُ', 'Al-Jabbar', 'The Compeller'),
  ('الْمُتَكَبِّرُ', 'Al-Mutakabbir', 'The Majestic'),
  ('الْخَالِقُ', 'Al-Khaliq', 'The Creator'),
  ('الْبَارِئُ', 'Al-Bari', 'The Evolver'),
  ('الْمُصَوِّرُ', 'Al-Musawwir', 'The Fashioner'),
  ('الْغَفَّارُ', 'Al-Ghaffar', 'The Ever-Forgiving'),
  ('الْقَهَّارُ', 'Al-Qahhar', 'The Subduer'),
  ('الْوَهَّابُ', 'Al-Wahhab', 'The Bestower'),
  ('الرَّزَّاقُ', 'Ar-Razzaq', 'The Provider'),
  ('الْفَتَّاحُ', 'Al-Fattah', 'The Opener'),
  ('الْعَلِيمُ', 'Al-Alim', 'The All-Knowing'),
  ('الْقَابِضُ', 'Al-Qabidh', 'The Withholder'),
  ('الْبَاسِطُ', 'Al-Basit', 'The Extender'),
  ('الْخَافِضُ', 'Al-Khafidh', 'The Humbler'),
  ('الرَّافِعُ', 'Ar-Rafi', 'The Exalter'),
  ('الْمُعِزُّ', 'Al-Muizz', 'The Honourer'),
  ('الْمُذِلُّ', 'Al-Mudhill', 'The Humiliator'),
  ('السَّمِيعُ', 'As-Sami', 'The All-Hearing'),
  ('الْبَصِيرُ', 'Al-Basir', 'The All-Seeing'),
  ('الْحَكَمُ', 'Al-Hakam', 'The Judge'),
  ('الْعَدْلُ', 'Al-Adl', 'The Just'),
  ('اللَّطِيفُ', 'Al-Latif', 'The Subtle One'),
  ('الْخَبِيرُ', 'Al-Khabir', 'The All-Aware'),
  ('الْحَلِيمُ', 'Al-Halim', 'The Forbearing'),
  ('الْعَظِيمُ', 'Al-Azim', 'The Magnificent'),
  ('الْغَفُورُ', 'Al-Ghafur', 'The All-Forgiving'),
  ('الشَّكُورُ', 'Ash-Shakur', 'The Appreciative'),
  ('الْعَلِيُّ', 'Al-Ali', 'The Most High'),
  ('الْكَبِيرُ', 'Al-Kabir', 'The Most Great'),
  ('الْحَفِيظُ', 'Al-Hafiz', 'The Preserver'),
  ('الْمُقِيتُ', 'Al-Muqit', 'The Nourisher'),
  ('الْحَسِيبُ', 'Al-Hasib', 'The Reckoner'),
  ('الْجَلِيلُ', 'Al-Jalil', 'The Majestic'),
  ('الْكَرِيمُ', 'Al-Karim', 'The Generous'),
  ('الرَّقِيبُ', 'Ar-Raqib', 'The Watchful'),
  ('الْمُجِيبُ', 'Al-Mujib', 'The Responsive'),
  ('الْوَاسِعُ', 'Al-Wasi', 'The All-Encompassing'),
  ('الْحَكِيمُ', 'Al-Hakim', 'The All-Wise'),
  ('الْوَدُودُ', 'Al-Wadud', 'The Most Loving'),
  ('الْمَجِيدُ', 'Al-Majid', 'The Most Glorious'),
  ('الْبَاعِثُ', 'Al-Baith', 'The Resurrector'),
  ('الشَّهِيدُ', 'Ash-Shahid', 'The Witness'),
  ('الْحَقُّ', 'Al-Haqq', 'The Truth'),
  ('الْوَكِيلُ', 'Al-Wakil', 'The Trustee'),
  ('الْقَوِيُّ', 'Al-Qawi', 'The All-Strong'),
  ('الْمَتِينُ', 'Al-Matin', 'The Firm'),
  ('الْوَلِيُّ', 'Al-Wali', 'The Protector'),
  ('الْحَمِيدُ', 'Al-Hamid', 'The All-Praised'),
  ('الْمُحْصِي', 'Al-Muhsi', 'The All-Enumerating'),
  ('الْمُبْدِئُ', 'Al-Mubdi', 'The Originator'),
  ('الْمُعِيدُ', 'Al-Muid', 'The Restorer'),
  ('الْمُحْيِي', 'Al-Muhyi', 'The Giver of Life'),
  ('الْمُمِيتُ', 'Al-Mumit', 'The Taker of Life'),
  ('الْحَيُّ', 'Al-Hayy', 'The Ever-Living'),
  ('الْقَيُّومُ', 'Al-Qayyum', 'The Self-Subsisting'),
  ('الْوَاجِدُ', 'Al-Wajid', 'The Finder'),
  ('الْمَاجِدُ', 'Al-Majid', 'The All-Noble'),
  ('الْوَاحِدُ', 'Al-Wahid', 'The One'),
  ('الْأَحَدُ', 'Al-Ahad', 'The Unique'),
  ('الصَّمَدُ', 'As-Samad', 'The Eternal'),
  ('الْقَادِرُ', 'Al-Qadir', 'The All-Powerful'),
  ('الْمُقْتَدِرُ', 'Al-Muqtadir', 'The Powerful'),
  ('الْمُقَدِّمُ', 'Al-Muqaddim', 'The Expediter'),
  ('الْمُؤَخِّرُ', 'Al-Muakhkhir', 'The Delayer'),
  ('الْأَوَّلُ', 'Al-Awwal', 'The First'),
  ('الْآخِرُ', 'Al-Akhir', 'The Last'),
  ('الظَّاهِرُ', 'Az-Zahir', 'The Manifest'),
  ('الْبَاطِنُ', 'Al-Batin', 'The Hidden'),
  ('الْوَالِي', 'Al-Wali', 'The Governor'),
  ('الْمُتَعَالِي', 'Al-Mutaali', 'The Self-Exalted'),
  ('الْبَرُّ', 'Al-Barr', 'The Source of Goodness'),
  ('التَّوَّابُ', 'At-Tawwab', 'The Ever-Pardoning'),
  ('الْمُنْتَقِمُ', 'Al-Muntaqim', 'The Avenger'),
  ('الْعَفُوُّ', 'Al-Afuww', 'The Pardoner'),
  ('الرَّؤُوفُ', 'Ar-Rauf', 'The Most Kind'),
  ('مَالِكُ الْمُلْكِ', 'Malik-ul-Mulk', 'Master of the Kingdom'),
  ('ذُو الْجَلَالِ وَالْإِكْرَامِ', 'Dhul-Jalal wal-Ikram', 'Lord of Majesty and Generosity'),
  ('الْمُقْسِطُ', 'Al-Muqsit', 'The Just One'),
  ('الْجَامِعُ', 'Al-Jami', 'The Gatherer'),
  ('الْغَنِيُّ', 'Al-Ghani', 'The Self-Sufficient'),
  ('الْمُغْنِي', 'Al-Mughni', 'The Enricher'),
  ('الْمَانِعُ', 'Al-Mani', 'The Preventer'),
  ('الضَّارُّ', 'Ad-Darr', 'The Distresser'),
  ('النَّافِعُ', 'An-Nafi', 'The Benefiter'),
  ('النُّورُ', 'An-Nur', 'The Light'),
  ('الْهَادِي', 'Al-Hadi', 'The Guide'),
  ('الْبَدِيعُ', 'Al-Badi', 'The Originator'),
  ('الْبَاقِي', 'Al-Baqi', 'The Ever-Lasting'),
  ('الْوَارِثُ', 'Al-Warith', 'The Inheritor'),
  ('الرَّشِيدُ', 'Ar-Rashid', 'The Guide to the Right Path'),
  ('الصَّبُورُ', 'As-Sabur', 'The Most Patient'),
];

class AsmaScreen extends StatefulWidget {
  const AsmaScreen({super.key});
  @override
  State<AsmaScreen> createState() => _AsmaScreenState();
}

class _AsmaScreenState extends State<AsmaScreen> {
  String _search = '';
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final filtered = _names
        .asMap()
        .entries
        .where((e) =>
            e.value.$2.toLowerCase().contains(_search.toLowerCase()) ||
            e.value.$3.toLowerCase().contains(_search.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('99 Names of Allah'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by name or meaning…',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onChanged: (v) => setState(() { _search = v; _selected = null; }),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10,
                childAspectRatio: 1.3,
              ),
              itemCount: filtered.length,
              itemBuilder: (ctx, i) {
                final idx = filtered[i].key;
                final name = filtered[i].value;
                final isSelected = _selected == idx;
                return GestureDetector(
                  onTap: () => setState(() => _selected = isSelected ? null : idx),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isSelected
                            ? [AppTheme.primaryDark, AppTheme.primaryMid]
                            : [AppTheme.primaryDark.withOpacity(0.08),
                               AppTheme.primaryMid.withOpacity(0.12)],
                      ),
                      border: Border.all(
                        color: isSelected ? AppTheme.accentGold : AppTheme.primaryDark.withOpacity(0.2),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${idx + 1}',
                            style: TextStyle(
                              fontSize: 11,
                              color: isSelected ? AppTheme.accentGold : AppTheme.primaryDark.withOpacity(0.5),
                            ),
                          ),
                          Text(
                            name.$1,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? AppTheme.accentGold : AppTheme.primaryDark,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            name.$2,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white : AppTheme.primaryDark,
                            ),
                          ),
                          if (isSelected)
                            Text(
                              name.$3,
                              style: const TextStyle(fontSize: 11, color: Colors.white70),
                              textAlign: TextAlign.center,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
