class PrayerTime {
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asr;
  final String maghrib;
  final String isha;
  final String date;
  final String hijriDate;

  const PrayerTime({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.date,
    required this.hijriDate,
  });

  /// Parses AlAdhan API response (legacy, kept for manual fallback)
  factory PrayerTime.fromJson(Map<String, dynamic> json) {
    final timings  = json['timings'] as Map<String, dynamic>;
    final dateData = json['date']    as Map<String, dynamic>;
    final hijri    = dateData['hijri'] as Map<String, dynamic>;
    return PrayerTime(
      fajr:      (timings['Fajr']    as String).split(' ').first,
      sunrise:   (timings['Sunrise'] as String).split(' ').first,
      dhuhr:     (timings['Dhuhr']   as String).split(' ').first,
      asr:       (timings['Asr']     as String).split(' ').first,
      maghrib:   (timings['Maghrib'] as String).split(' ').first,
      isha:      (timings['Isha']    as String).split(' ').first,
      date:      dateData['readable'] as String? ?? '',
      hijriDate: '${hijri['day']} ${(hijri['month'] as Map)['en']} ${hijri['year']} AH',
    );
  }

  /// Parses islamicapi.com response — data field passed directly
  factory PrayerTime.fromIslamicApi(Map<String, dynamic> data) {
    final times    = data['times']    as Map<String, dynamic>;
    final dateData = data['date']     as Map<String, dynamic>;
    final hijri    = dateData['hijri'] as Map<String, dynamic>;
    final hMonth   = (hijri['month'] as Map<String, dynamic>)['en'] as String;
    return PrayerTime(
      fajr:      times['Fajr']    as String,
      sunrise:   times['Sunrise'] as String,
      dhuhr:     times['Dhuhr']   as String,
      asr:       times['Asr']     as String,
      maghrib:   times['Maghrib'] as String,
      isha:      times['Isha']    as String,
      date:      dateData['readable'] as String? ?? '',
      hijriDate: '${hijri['day']} $hMonth ${hijri['year']} AH',
    );
  }


  Map<String, dynamic> toMap() => {
    'fajr': fajr, 'sunrise': sunrise, 'dhuhr': dhuhr,
    'asr': asr, 'maghrib': maghrib, 'isha': isha,
    'date': date, 'hijri_date': hijriDate,
  };

  factory PrayerTime.fromMap(Map<String, dynamic> m) => PrayerTime(
    fajr: m['fajr'], sunrise: m['sunrise'], dhuhr: m['dhuhr'],
    asr: m['asr'], maghrib: m['maghrib'], isha: m['isha'],
    date: m['date'], hijriDate: m['hijri_date'],
  );
}
