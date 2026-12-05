import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state.dart';
import '../theme.dart';
import 'home.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen();
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _f = 0; // 0 all, 1 disease, 2 healthy
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = s.history.where((h) => _f == 0 || (_f == 1 && !h.healthy) || (_f == 2 && h.healthy)).toList();
    Widget chip(int i, String label) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: ChoiceChip(label: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: _f == i ? Colors.white : C.dark)), selected: _f == i, selectedColor: C.forest, backgroundColor: Colors.white, showCheckmark: false, onSelected: (_) => setState(() => _f = i)),
        );
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 20), children: [
        Text(s.t('history'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Row(children: [chip(0, s.t('all')), chip(1, s.t('disease')), chip(2, s.t('healthy'))]),
        const SizedBox(height: 12),
        if (items.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(s.t('no_history'), textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600))),
        for (final h in items) HistoryTile(h),
        const SizedBox(height: 8),
        Text(s.t('history_note'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: C.muted)),
      ]),
    );
  }
}
