import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    Widget row(String title, Widget trailing) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Panel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))), trailing]),
          ),
        );
    Widget scaleBtn(double v, double size) => InkWell(
          onTap: () => s.setScale(v),
          child: Container(
            width: 48, height: 48, alignment: Alignment.center,
            decoration: BoxDecoration(color: s.textScale == v ? C.pale : null, borderRadius: BorderRadius.circular(12)),
            child: Text('A', style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: C.forest)),
          ),
        );
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 20), children: [
        Text(s.t('settings'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: C.forest, borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            CircleAvatar(radius: 24, backgroundColor: C.amber, child: Text(s.userName.isEmpty ? 'F' : s.userName[0].toUpperCase(), style: const TextStyle(color: C.dark, fontWeight: FontWeight.w800, fontSize: 18))),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.userName.isEmpty ? s.t('app_name') : s.userName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                if (s.phone.isNotEmpty) Text('+92 ${s.phone}', style: const TextStyle(color: Color(0xFFD5DCCF), fontSize: 13)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        row(s.t('language'), DropdownButton<String>(
          value: s.lang, underline: const SizedBox.shrink(),
          items: const [DropdownMenuItem(value: 'ur', child: Text('اردو')), DropdownMenuItem(value: 'ps', child: Text('پښتو (Beta)')), DropdownMenuItem(value: 'en', child: Text('English'))],
          onChanged: (v) { if (v != null) s.setLang(v); },
        )),
        row(s.t('voice_replies'), Switch(value: s.voiceReplies, activeColor: C.forest, onChanged: s.setVoice)),
        row(s.t('reduce_motion'), Switch(value: s.reduceMotion, activeColor: C.forest, onChanged: s.setReduce)),
        row(s.t('text_size'), Row(mainAxisSize: MainAxisSize.min, children: [scaleBtn(1.0, 14), scaleBtn(1.15, 19), scaleBtn(1.3, 24)])),
        row(s.t('my_location'), DropdownButton<String>(
          value: s.cityName, underline: const SizedBox.shrink(),
          items: [for (final c in cities) DropdownMenuItem(value: c.name, child: Text(c.name))],
          onChanged: (v) { if (v != null) s.setCity(v); },
        )),
        const SizedBox(height: 6),
        BigButton(s.t('clear_history'), outlined: true, onTap: () => s.clearHistory()),
        const SizedBox(height: 16),
        const Text('FarmGuide 0.1.0\nAKTI Peshawar · Huawei HCCDA-AI\nMaooz Gul · Sartaj Khan', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: C.muted)),
      ]),
    );
  }
}
