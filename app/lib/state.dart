import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'i18n.dart';
import 'models.dart';

class City {
  final String name;
  final double lat, lon;
  const City(this.name, this.lat, this.lon);
}

const cities = <City>[
  City('Peshawar', 34.0151, 71.5249),
  City('Mardan', 34.1986, 72.0404),
  City('Islamabad', 33.6844, 73.0479),
  City('Lahore', 31.5497, 74.3436),
  City('Faisalabad', 31.4504, 73.1350),
  City('Multan', 30.1575, 71.5249),
  City('Quetta', 30.1798, 66.9750),
  City('Karachi', 24.8607, 67.0011),
];

/// Crops for photo diagnosis (the 14 PlantVillage crops). English name -> Urdu name.
const cropList = <MapEntry<String, String>>[
  MapEntry('Tomato', 'ٹماٹر'), MapEntry('Potato', 'آلو'), MapEntry('Maize', 'مکئی'), MapEntry('Pepper', 'مرچ'),
  MapEntry('Apple', 'سیب'), MapEntry('Grape', 'انگور'), MapEntry('Peach', 'آڑو'), MapEntry('Orange', 'مالٹا'),
  MapEntry('Strawberry', 'اسٹرابیری'), MapEntry('Squash', 'کدو'), MapEntry('Soybean', 'سویابین'), MapEntry('Cherry', 'چیری'),
  MapEntry('Blueberry', 'بلیو بیری'), MapEntry('Raspberry', 'رسبری'),
];

class AppState extends ChangeNotifier {
  bool loaded = false, onboarded = false, voiceReplies = true;
  String lang = 'ur', userName = '', phone = '', cityName = 'Peshawar';
  double textScale = 1.0;
  bool reduceMotion = false;
  String? selectedCrop; // null = let the app find it
  List<HistoryItem> history = [];
  SharedPreferences? _p;

  bool get rtl => lang == 'ur' || lang == 'ps';
  City get city => cities.firstWhere((c) => c.name == cityName, orElse: () => cities.first);
  String t(String key) => tr(lang, key);
  String cropName(String en) {
    if (lang != 'ur') return en;
    for (final e in cropList) {
      if (e.key == en) return e.value;
    }
    return en;
  }

  Future<void> load() async {
    final p = _p = await SharedPreferences.getInstance();
    lang = p.getString('lang') ?? 'ur';
    onboarded = p.getBool('onboarded') ?? false;
    voiceReplies = p.getBool('voice') ?? true;
    textScale = p.getDouble('scale') ?? 1.0;
    reduceMotion = p.getBool('reduce') ?? false;
    cityName = p.getString('city') ?? 'Peshawar';
    userName = p.getString('name') ?? '';
    phone = p.getString('phone') ?? '';
    try {
      history = (jsonDecode(p.getString('history') ?? '[]') as List)
          .map((e) => HistoryItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      history = [];
    }
    loaded = true;
    notifyListeners();
  }

  void setLang(String v) { lang = v; _p?.setString('lang', v); notifyListeners(); }
  void setVoice(bool v) { voiceReplies = v; _p?.setBool('voice', v); notifyListeners(); }
  void setReduce(bool v) { reduceMotion = v; _p?.setBool('reduce', v); notifyListeners(); }
  void setScale(double v) { textScale = v; _p?.setDouble('scale', v); notifyListeners(); }
  void setCity(String v) { cityName = v; _p?.setString('city', v); notifyListeners(); }
  void setCrop(String? v) { selectedCrop = v; notifyListeners(); }
  void finishOnboarding({String name = '', String phone = ''}) {
    userName = name; this.phone = phone; onboarded = true;
    _p?.setBool('onboarded', true); _p?.setString('name', name); _p?.setString('phone', phone);
    notifyListeners();
  }

  void addHistory(Diagnosis d) {
    history.insert(0, HistoryItem(d.crop, d.disease, d.healthy, d.confidence, DateTime.now()));
    if (history.length > 50) history = history.sublist(0, 50);
    _saveHistory();
    notifyListeners();
  }

  void clearHistory() { history = []; _saveHistory(); notifyListeners(); }
  void _saveHistory() => _p?.setString('history', jsonEncode(history.map((e) => e.toJson()).toList()));
}

extension Tr on BuildContext {
  /// Watches the app state, so the screen rebuilds when the language changes.
  String tx(String key) => watch<AppState>().t(key);
  AppState get app => read<AppState>();
}
