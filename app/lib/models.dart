class Candidate {
  final String crop, disease;
  final double confidence;
  Candidate(this.crop, this.disease, this.confidence);
  factory Candidate.fromJson(Map<String, dynamic> j) =>
      Candidate(j['crop'] as String, j['disease'] as String, (j['confidence'] as num).toDouble());
}

class Source {
  final String title;
  final int? page;
  Source(this.title, this.page);
  factory Source.fromJson(Map<String, dynamic> j) => Source(j['title'] as String, j['page'] as int?);
  String get label => page == null ? title : '$title, p.$page';
}

class Diagnosis {
  final String crop, disease;
  final bool healthy, needsRetake, adviceAvailable, demo;
  final double confidence;
  final List<Candidate> top3;
  final List<String> steps;
  final List<Source> sources;
  Diagnosis({
    required this.crop, required this.disease, required this.healthy, required this.needsRetake,
    required this.adviceAvailable, required this.confidence, required this.top3,
    required this.steps, required this.sources, this.demo = false,
  });

  factory Diagnosis.fromJson(Map<String, dynamic> j) => Diagnosis(
        crop: j['crop'] as String,
        disease: j['disease'] as String,
        healthy: j['healthy'] as bool,
        needsRetake: j['needs_retake'] as bool,
        adviceAvailable: (j['advice_available'] ?? false) as bool,
        confidence: (j['confidence'] as num).toDouble(),
        top3: ((j['top3'] ?? []) as List).map((e) => Candidate.fromJson(e as Map<String, dynamic>)).toList(),
        steps: ((j['steps'] ?? []) as List).map((e) => e.toString()).toList(),
        sources: ((j['sources'] ?? []) as List).map((e) => Source.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class AskAnswer {
  final String text;
  final List<Source> sources;
  final bool fromGuides;
  AskAnswer(this.text, this.sources, this.fromGuides);
  factory AskAnswer.fromJson(Map<String, dynamic> j) => AskAnswer(
        j['answer'] as String,
        ((j['sources'] ?? []) as List).map((e) => Source.fromJson(e as Map<String, dynamic>)).toList(),
        (j['from_guides'] ?? false) as bool,
      );
}

class HistoryItem {
  final String crop, disease;
  final bool healthy;
  final double confidence;
  final DateTime at;
  HistoryItem(this.crop, this.disease, this.healthy, this.confidence, this.at);
  Map<String, dynamic> toJson() =>
      {'crop': crop, 'disease': disease, 'healthy': healthy, 'confidence': confidence, 'at': at.toIso8601String()};
  factory HistoryItem.fromJson(Map<String, dynamic> j) => HistoryItem(
      j['crop'] as String, j['disease'] as String, j['healthy'] as bool, (j['confidence'] as num).toDouble(), DateTime.parse(j['at'] as String));
}

class HourSlot {
  final int hour;
  final double temp, wind, rain; // rain = highest chance in this hour and the next 3 hours (wash-off risk)
  final bool day;
  HourSlot(this.hour, this.temp, this.wind, this.rain, [this.day = true]);

  /// Starting rules for "good time to spray". They are a plain default and should be checked
  /// against the spraying advice in your guides before release.
  String get verdict {
    if (rain > 40 || wind > 15) return 'avoid';
    // Very calm air (under about 3 km/h) can trap spray near the ground (temperature inversion), so "wait".
    if (!day) return 'wait';
    if (rain <= 20 && wind >= 3 && wind <= 10 && temp <= 32 && temp >= 10) return 'good';
    return 'wait';
  }
}

class DayForecast {
  final DateTime date;
  final double tempMax, rainMax;
  DayForecast(this.date, this.tempMax, this.rainMax);
}

class Weather {
  final List<HourSlot> today;
  final List<DayForecast> days;
  final HourSlot now;
  Weather(this.today, this.days, this.now);

  /// Longest run of consecutive good hours between 06:00 and 19:00, as (startHour, endHour).
  (int, int)? get bestWindow {
    (int, int)? best;
    int? s;
    int? prev;
    void close() {
      if (s != null && prev != null) {
        final len = prev! - s! + 1;
        if (best == null || len > best!.$2 - best!.$1 + 1) best = (s!, prev!);
      }
      s = null;
    }
    for (final h in today.where((h) => h.day)) {
      if (h.verdict == 'good') {
        if (s == null) s = h.hour;
        prev = h.hour;
      } else {
        close();
      }
    }
    close();
    return best;
  }
}
