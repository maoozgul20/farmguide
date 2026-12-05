import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

/// Bottom sheet that listens to the farmer, shows what it heard, and asks "is that right?".
/// Returns the confirmed text, or null.
Future<String?> showVoiceSheet(BuildContext context, String lang) {
  return showModalBottomSheet<String>(
    context: context, isScrollControlled: true, backgroundColor: C.forest, isDismissible: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _VoiceSheet(lang: lang),
  );
}

class _VoiceSheet extends StatefulWidget {
  final String lang;
  const _VoiceSheet({required this.lang});
  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> with SingleTickerProviderStateMixin {
  final SpeechToText _stt = SpeechToText();
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  String _heard = '';
  bool _listening = false, _unavailable = false, _done = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() { _heard = ''; _done = false; _unavailable = false; });
    final ok = await _stt.initialize(onStatus: (s) {
      if (!mounted) return;
      if (s == 'done' || s == 'notListening') setState(() { _listening = false; _done = _heard.isNotEmpty; });
    }, onError: (_) { if (mounted) setState(() => _listening = false); });
    if (!ok) { if (mounted) setState(() => _unavailable = true); return; }
    final want = widget.lang == 'ur' ? 'ur' : (widget.lang == 'ps' ? 'ps' : 'en');
    String? locale;
    for (final l in await _stt.locales()) {
      if (l.localeId.toLowerCase().startsWith(want)) { locale = l.localeId; break; }
    }
    if (locale == null && want != 'en') { if (mounted) setState(() => _unavailable = true); return; }
    setState(() => _listening = true);
    await _stt.listen(
      localeId: locale,
      onResult: (r) { if (mounted) setState(() { _heard = r.recognizedWords; if (r.finalResult) { _listening = false; _done = _heard.isNotEmpty; } }); },
      listenFor: const Duration(seconds: 25),
      pauseFor: const Duration(seconds: 3),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    _stt.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = (String k) => context.tx(k);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_unavailable ? t('no_voice') : (_listening ? t('listening') : t('i_heard')),
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          SizedBox(
            height: 150,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => Stack(alignment: Alignment.center, children: [
                if (_listening && !context.read<AppState>().reduceMotion)
                  for (final k in [0.0, 0.5])
                    Container(
                      width: 90 + 80 * ((_pulse.value + k) % 1), height: 90 + 80 * ((_pulse.value + k) % 1),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.mint.withOpacity(1 - ((_pulse.value + k) % 1)), width: 2)),
                    ),
                Container(
                  width: 84, height: 84,
                  decoration: const BoxDecoration(color: C.amber, shape: BoxShape.circle),
                  child: const Icon(Icons.mic, size: 44, color: C.dark),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity, padding: const EdgeInsets.all(16), constraints: const BoxConstraints(minHeight: 70),
            decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(18)),
            child: Text(_heard.isEmpty ? '...' : _heard, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: BigButton(t('say_again'), icon: Icons.refresh, outlined: true, onTap: () { _stt.cancel(); _start(); })),
            const SizedBox(width: 10),
            Expanded(child: BigButton(t('yes_right'), icon: Icons.check, bg: C.amber, fg: C.dark, onTap: _heard.isEmpty ? null : () => Navigator.pop(context, _heard))),
          ]),
        ]),
      ),
    );
  }
}
