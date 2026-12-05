import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../tts.dart';
import '../widgets.dart';
import 'voice.dart';

class _Msg {
  final bool mine;
  final String text;
  final List<Source> sources;
  final bool fromGuides;
  _Msg(this.mine, this.text, {this.sources = const [], this.fromGuides = true});
}

/// Follow-up questions. With a crop and disease the answers are scoped to them.
class AskScreen extends StatefulWidget {
  final bool standalone; // true when pushed as its own page (shows a back button)
  final String? crop, disease, initialQuestion;
  const AskScreen({this.standalone = false, this.crop, this.disease, this.initialQuestion});
  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> {
  final _msgs = <_Msg>[];
  final _ctl = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuestion != null) WidgetsBinding.instance.addPostFrameCallback((_) => _send(widget.initialQuestion!));
  }

  @override
  void dispose() { _ctl.dispose(); _scroll.dispose(); Speaker.stop(); super.dispose(); }

  Future<void> _send(String q) async {
    q = q.trim();
    if (q.isEmpty || _busy) return;
    final app = context.read<AppState>();
    setState(() { _msgs.add(_Msg(true, q)); _busy = true; _ctl.clear(); });
    _toEnd();
    try {
      final a = await Api.ask(q, app.lang, crop: widget.crop ?? app.selectedCrop, disease: widget.disease);
      if (!mounted) return;
      setState(() => _msgs.add(_Msg(false, a.text, sources: a.sources, fromGuides: a.fromGuides)));
      if (app.voiceReplies) Speaker.say(a.text, app.lang);
    } on ApiException {
      if (mounted) setState(() => _msgs.add(_Msg(false, app.t('err_net'), fromGuides: false)));
    }
    if (mounted) setState(() => _busy = false);
    _toEnd();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent + 200, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final ctx = widget.crop == null ? null : '${s.cropName(widget.crop!)}${widget.disease == null ? '' : ' · ${widget.disease}'}';
    return FarmScaffold(
      appBar: AppBar(automaticallyImplyLeading: widget.standalone, title: Text(s.t('ask_title'))),
      body: SafeArea(
        child: Column(children: [
          const DemoBanner(),
          if (ctx != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(alignment: AlignmentDirectional.centerStart, child: Tag('$ctx · ${s.t('ctx_note')}')),
            ),
          Expanded(
            child: _msgs.isEmpty
                ? Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(s.t('ask_hint'), textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600, fontSize: 15))))
                : ListView.builder(
                    controller: _scroll, padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), itemCount: _msgs.length + (_busy ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i == _msgs.length) return const Align(alignment: AlignmentDirectional.centerStart, child: Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: C.forest))));
                      final m = _msgs[i];
                      return _bubble(s, m);
                    },
                  ),
          ),
          SizedBox(
            height: 48,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
              for (final k in ['sugg1', 'sugg2', 'sugg3'])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ActionChip(label: Text(s.t(k), style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: Colors.white, side: const BorderSide(color: C.line), onPressed: () => _send(s.t(k))),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _ctl, onSubmitted: _send, textInputAction: TextInputAction.send,
                  decoration: InputDecoration(
                    hintText: s.t('type_q'), filled: true, fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: const BorderSide(color: C.line)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: const BorderSide(color: C.line)),
                    suffixIcon: IconButton(icon: const Icon(Icons.send, color: C.forest), onPressed: () => _send(_ctl.text), tooltip: s.t('ask_q')),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: C.amber, shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () async {
                    final t = await showVoiceSheet(context, s.lang);
                    if (t != null) _send(t);
                  },
                  child: const SizedBox(width: 56, height: 56, child: Icon(Icons.mic, size: 28, color: C.dark)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _bubble(AppState s, _Msg m) {
    final mine = m.mine;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        decoration: BoxDecoration(
          color: mine ? C.forest : const Color(0xCCFFFFFF),
          borderRadius: BorderRadius.circular(20),
          border: mine ? null : Border.all(color: C.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(m.text, style: TextStyle(color: mine ? Colors.white : C.dark, fontSize: 15, fontWeight: FontWeight.w600, height: 1.4)),
          if (!mine && m.sources.isNotEmpty) ...[const SizedBox(height: 8), SourceChips(m.sources.map((e) => e.label).toList())],
          if (!mine && m.fromGuides) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 40)),
              onPressed: () => Speaker.say(m.text, s.lang),
              icon: const Icon(Icons.volume_up, color: C.forest, size: 20),
              label: Text(s.t('listen'), style: const TextStyle(color: C.forest, fontWeight: FontWeight.w800)),
            ),
          ],
        ]),
      ),
    );
  }
}
