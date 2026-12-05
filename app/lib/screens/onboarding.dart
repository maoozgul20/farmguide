import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    Widget card(String code, String native, String english, String sub, {String? badge}) {
      final on = s.lang == code;
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Material(
          color: on ? C.pale : Colors.white,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => context.read<AppState>().setLang(code),
            child: Container(
              constraints: const BoxConstraints(minHeight: 96),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: on ? C.forest : C.line, width: on ? 2 : 1)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(native, style: code == 'en' ? const TextStyle(fontSize: 26, fontWeight: FontWeight.w600) : GoogleFonts.notoNastaliqUrdu(fontSize: 26, fontWeight: FontWeight.w600)),
                    Row(children: [
                      Text(english, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: C.muted)),
                      if (badge != null) ...[const SizedBox(width: 8), Tag(badge, bg: C.amber, fg: C.dark)],
                    ]),
                    Text(sub, style: const TextStyle(fontSize: 12, color: C.muted)),
                  ]),
                ),
                Icon(on ? Icons.check_circle : Icons.circle_outlined, color: on ? C.forest : C.line, size: 32),
              ]),
            ),
          ),
        ),
      );
    }

    return FarmScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const AppLogo(size: 56),
            const SizedBox(height: 20),
            Text('Choose your language', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            Text('اپنی زبان چنیں', style: GoogleFonts.notoNastaliqUrdu(fontSize: 22, color: C.muted)),
            const SizedBox(height: 18),
            card('ur', 'اردو', 'Urdu', 'Full voice and text'),
            card('ps', 'پښتو', 'Pashto', 'Text and voice', badge: 'Beta'),
            card('en', 'English', 'English', 'Text and voice'),
            Text(s.t('lang_note'), style: const TextStyle(fontSize: 13, color: C.muted)),
            const Spacer(),
            BigButton(s.t('continue'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()))),
          ]),
        ),
      ),
    );
  }
}

/// Profile is stored only on this phone. There is no SMS login yet (that needs a server database).
class LoginScreen extends StatefulWidget {
  const LoginScreen();
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController(), _phone = TextEditingController();
  @override
  void dispose() { _name.dispose(); _phone.dispose(); super.dispose(); }

  void _done({bool skip = false}) {
    context.read<AppState>().finishOnboarding(name: skip ? '' : _name.text.trim(), phone: skip ? '' : _phone.text.trim());
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tx;
    return FarmScaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const AppLogo(size: 64),
            const SizedBox(height: 18),
            Text(t('welcome'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 24),
            Text(t('name'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            TextField(controller: _name, textInputAction: TextInputAction.next, decoration: _dec()),
            const SizedBox(height: 16),
            Text(t('mobile'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: _dec(prefix: '+92  ')),
            const SizedBox(height: 24),
            BigButton(t('continue'), bg: C.amber, fg: C.dark, onTap: _done),
            const SizedBox(height: 12),
            BigButton(t('guest'), outlined: true, onTap: () => _done(skip: true)),
            const SizedBox(height: 20),
            Text(t('privacy'), style: const TextStyle(fontSize: 12, color: C.muted)),
          ]),
        ),
      ),
    );
  }

  InputDecoration _dec({String? prefix}) => InputDecoration(
        prefixText: prefix, filled: true, fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.forest, width: 1.5)),
      );
}
