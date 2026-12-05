import 'package:flutter/material.dart';
import '../fx.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'ask.dart';
import 'history.dart';
import 'home.dart';
import 'settings.dart';

class MainShell extends StatefulWidget {
  const MainShell();
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _i = 0;

  Widget _item(int idx, IconData off, IconData on, String label) {
    final sel = _i == idx;
    return Expanded(
      flex: sel ? 3 : 2,
      child: Pressable(
        onTap: () => setState(() => _i = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: sel ? const LinearGradient(colors: [Color(0xFFF3D98F), C.amber]) : null,
            boxShadow: sel ? const [BoxShadow(color: Color(0x44E8B94F), blurRadius: 12, offset: Offset(0, 4))] : null,
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
            AnimatedScale(scale: sel ? 1.15 : 1.0, duration: const Duration(milliseconds: 280), child: Icon(sel ? on : off, color: sel ? C.dark : C.forest, size: 26)),
            if (sel) ...[
              const SizedBox(width: 6),
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: C.dark))),
            ],
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tx;
    return FarmScaffold(
      body: IndexedStack(index: _i, children: const [HomeScreen(), HistoryScreen(), AskScreen(), SettingsScreen()]),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Glass(
            radius: 34, blur: 12, opacity: .55, padding: const EdgeInsets.all(6),
            child: Row(children: [
              _item(0, Icons.home_outlined, Icons.home_rounded, t('home')),
              _item(1, Icons.history, Icons.history, t('history')),
              _item(2, Icons.menu_book_outlined, Icons.menu_book_rounded, t('guides')),
              _item(3, Icons.settings_outlined, Icons.settings_rounded, t('settings')),
            ]),
          ),
        ),
      ),
    );
  }
}
