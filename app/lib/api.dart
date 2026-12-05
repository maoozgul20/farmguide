import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'config.dart';
import 'models.dart';

class ApiException implements Exception {
  final String kind; // 'net' | 'model' | 'other'
  ApiException(this.kind);
}

class Api {
  static Future<Diagnosis> diagnose(File photo, String lang) async {
    if (demoMode) {
      await Future.delayed(const Duration(seconds: 2));
      return Diagnosis(
        crop: 'Tomato', disease: 'Early blight', healthy: false, needsRetake: false, adviceAvailable: true, confidence: 0.94, demo: true,
        top3: [Candidate('Tomato', 'Late blight', 0.04), Candidate('Tomato', 'Septoria leaf spot', 0.01)],
        steps: ['Remove and bin the spotted lower leaves.', 'Water at the base and keep leaves dry.', 'Follow the product label for any spray.'],
        sources: [Source('Demo guide', 1)],
      );
    }
    try {
      final req = http.MultipartRequest('POST', Uri.parse('$apiBase/diagnose'))
        ..fields['lang'] = lang
        ..files.add(await http.MultipartFile.fromPath('image', photo.path));
      final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 60)));
      if (res.statusCode == 503) throw ApiException('model');
      if (res.statusCode != 200) throw ApiException('other');
      return Diagnosis.fromJson(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('net');
    } on SocketException {
      throw ApiException('net');
    } catch (_) {
      throw ApiException('other');
    }
  }

  static Future<AskAnswer> ask(String question, String lang, {String? crop, String? disease}) async {
    if (demoMode) {
      await Future.delayed(const Duration(milliseconds: 900));
      return AskAnswer('Demo answer: with a server connected, this will come only from the agriculture guides.', [Source('Demo guide', 1)], true);
    }
    try {
      final res = await http
          .post(Uri.parse('$apiBase/ask'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'question': question, 'lang': lang, 'crop': crop, 'disease': disease}))
          .timeout(const Duration(seconds: 45));
      if (res.statusCode != 200) throw ApiException('other');
      return AskAnswer.fromJson(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('net');
    } on SocketException {
      throw ApiException('net');
    } catch (_) {
      throw ApiException('other');
    }
  }

  /// Open-Meteo: free, no key.
  static Future<Weather> weather(double lat, double lon) async {
    final uri = Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon'
        '&hourly=temperature_2m,precipitation_probability,wind_speed_10m,is_day'
        '&daily=temperature_2m_max,precipitation_probability_max&timezone=auto&forecast_days=3');
    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) throw ApiException('net');
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      final h = j['hourly'] as Map<String, dynamic>;
      final times = (h['time'] as List).cast<String>();
      final temp = (h['temperature_2m'] as List).map((e) => (e as num?)?.toDouble() ?? 0.0).toList();
      final rain = (h['precipitation_probability'] as List).map((e) => (e as num?)?.toDouble() ?? 0.0).toList();
      final wind = (h['wind_speed_10m'] as List).map((e) => (e as num?)?.toDouble() ?? 0.0).toList();
      final isDay = (h['is_day'] as List).map((e) => ((e as num?) ?? 1) == 1).toList();
      final today = <HourSlot>[];
      final todayStr = times.first.substring(0, 10);
      for (var i = 0; i < times.length; i++) {
        if (times[i].startsWith(todayStr)) {
          var rainAhead = rain[i];
          for (var k = 1; k <= 3 && i + k < rain.length; k++) {
            if (rain[i + k] > rainAhead) rainAhead = rain[i + k];
          }
          today.add(HourSlot(int.parse(times[i].substring(11, 13)), temp[i], wind[i], rainAhead, isDay[i]));
        }
      }
      final d = j['daily'] as Map<String, dynamic>;
      final dates = (d['time'] as List).cast<String>();
      final tmax = (d['temperature_2m_max'] as List).map((e) => (e as num).toDouble()).toList();
      final rmax = (d['precipitation_probability_max'] as List).map((e) => (e as num?)?.toDouble() ?? 0.0).toList();
      final days = [for (var i = 0; i < dates.length; i++) DayForecast(DateTime.parse(dates[i]), tmax[i], rmax[i])];
      final nowH = DateTime.now().hour;
      final now = today.firstWhere((s) => s.hour == nowH, orElse: () => today.first);
      return Weather(today, days, now);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('net');
    }
  }
}
