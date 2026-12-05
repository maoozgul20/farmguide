import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class SprayScreen extends StatefulWidget {
  const SprayScreen();
  @override
  State<SprayScreen> createState() => _SprayScreenState();
}

class _SprayScreenState extends State<SprayScreen> {
  Future<Weather>? _f;
  String? _city;

  void _load(AppState s) {
    _city = s.cityName;
    _f = Api.weather(s.city.lat, s.city.lon);
  }

  String _h(int h) => '${h % 12 == 0 ? 12 : h % 12}${h < 12 ? 'AM' : 'PM'}';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (_f == null || _city != s.cityName) _load(s);
    return FarmScaffold(
      appBar: AppBar(title: Text(s.t('spray_title'))),
      body: SafeArea(
        child: FutureBuilder<Weather>(
          future: _f,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: C.forest));
            if (snap.hasError || !snap.hasData) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.cloud_off, size: 56, color: C.muted),
                  const SizedBox(height: 12),
                  Text(s.t('err_net'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  const SizedBox(height: 16),
                  BigButton(s.t('try_again'), icon: Icons.refresh, onTap: () => setState(() => _load(s))),
                ]),
              );
            }
            final w = snap.data!;
            final best = w.bestWindow;
            final slots = w.today.where((e) => e.hour >= 6 && e.hour <= 18 && e.hour % 2 == 0).toList();
            return ListView(padding: const EdgeInsets.all(20), children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: C.forest, borderRadius: BorderRadius.circular(24)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${s.cityName} · ${s.t('best_time')}', style: const TextStyle(color: Color(0xFFD5DCCF), fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(best == null ? s.t('no_good') : '${_h(best.$1)} - ${_h(best.$2 + 1)}', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  Row(children: [
                    _stat(Icons.air, '${w.now.wind.round()} km/h', s.t('wind')),
                    const SizedBox(width: 8),
                    _stat(Icons.water_drop_outlined, '${w.now.rain.round()}%', s.t('rain')),
                    const SizedBox(width: 8),
                    _stat(Icons.thermostat, '${w.now.temp.round()}°C', s.t('temp')),
                  ]),
                ]),
              ),
              const SizedBox(height: 14),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.t('today_hours'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 12),
                  Row(children: [for (final e in slots) Expanded(child: _slot(s, e))]),
                ]),
              ),
              const SizedBox(height: 12),
              for (var i = 1; i < w.days.length && i <= 2; i++) _day(s, w.days[i], i),
              const SizedBox(height: 8),
              Text(s.t('weather_src'), style: const TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)),
            ]);
          },
        ),
      ),
    );
  }

  Widget _stat(IconData ic, String v, String l) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Icon(ic, color: C.amber, size: 22),
            Text(v, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
            Text(l, style: const TextStyle(color: Color(0xFFD5DCCF), fontSize: 11), textAlign: TextAlign.center),
          ]),
        ),
      );

  Widget _slot(AppState s, HourSlot e) {
    final v = e.verdict;
    final bg = v == 'good' ? C.leaf : (v == 'avoid' ? C.redPale : C.amberPale);
    final fg = v == 'good' ? Colors.white : (v == 'avoid' ? C.red : C.dark);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(children: [
        Container(
          height: 56, alignment: Alignment.center,
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
          child: Text(s.t(v), style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 11), textAlign: TextAlign.center),
        ),
        const SizedBox(height: 4),
        Text(_h(e.hour), style: const TextStyle(fontSize: 10, color: C.muted, fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _day(AppState s, DayForecast d, int i) {
    final bad = d.rainMax >= 60;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Panel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          SizedBox(width: 84, child: Text(i == 1 ? s.t('tomorrow') : s.t('day_after'), style: const TextStyle(fontWeight: FontWeight.w800))),
          Expanded(child: Text('${d.tempMax.round()}°C · ${s.t('rain')} ${d.rainMax.round()}%', style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600, fontSize: 13))),
          Text(bad ? s.t('do_not_spray') : s.t('ok_spray'), style: TextStyle(color: bad ? C.red : C.leaf, fontWeight: FontWeight.w800, fontSize: 12)),
        ]),
      ),
    );
  }
}
