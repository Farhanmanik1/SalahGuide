import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  final lengths = <int>[];
  for (int i = 1; i <= 30; i++) {
    final res = await http.get(Uri.parse('https://api.github.com/repos/Sachal2508/AL-Quran-App-Quran-Images/contents/quran_15line/juz_$i'));
    if (res.statusCode == 200) {
      final list = jsonDecode(res.body) as List;
      lengths.add(list.length);
    } else {
      print('Error on juz $i');
      lengths.add(20); // fallback
    }
  }
  print(lengths);
}
