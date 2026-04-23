import 'package:dio/dio.dart';

void main() async {
  final dio = Dio();
  try {
    final r = await dio.get('https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/eng-riyadussalihin.json');
    print(r.data['metadata']);
    print(r.data['hadiths'][0]);
  } catch (e) {
    print(e);
  }
}
