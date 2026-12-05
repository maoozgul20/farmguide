import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'state.dart';
import 'theme.dart';
import 'fx.dart';
import 'widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ChangeNotifierProvider(create: (_) => AppState()..load(), child: const FarmGuideApp()));
}

class FarmGuideApp extends StatelessWidget {
  const FarmGuideApp();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return MaterialApp(
      title: 'FarmGuide',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(s.lang),
      builder: (ctx, child) => Directionality(
        textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: MediaQuery(
          data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(s.textScale)),
          child: Stack(children: [const Positioned.fill(child: FarmBackground()), child ?? const SizedBox.shrink()]),
        ),
      ),
      home: !s.loaded ? const _Splash() : (s.onboarded ? const MainShell() : const LanguageScreen()),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => const Scaffold(backgroundColor: C.forest, body: Center(child: AppLogo(size: 96)));
}
