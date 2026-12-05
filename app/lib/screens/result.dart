import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../fx.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../tts.dart';
import '../widgets.dart';
import 'ask.dart';
import 'crops.dart';

class ResultScreen extends StatefulWidget {
  final File photo;
  const ResultScreen({required this.photo});
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  Diagnosis? _d;
  String? _error; // 'net' | 'model' | 'other'
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() { Speaker.stop(); super.dispose(); }

  Future<void> _run() async {
    setState(() { _loading = true; _error = null; });
    final app = context.read<AppState>();
    try {
      final d = await Api.diagnose(widget.photo, app.lang);
      if (!mounted) return;
      if (!d.needsRetake) app.addHistory(d);
      setState(() { _d = d; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.kind; _loading = false; });
    }
  }

  void _listen(Diagnosis d) {
    final s = context.read<AppState>();
    final text = d.healthy
        ? '${s.cropName(d.crop)}. ${s.t('healthy_msg')}'
        : '${s.cropName(d.crop)}. ${d.disease}. ${s.t('what_to_do')}. ${d.steps.join(' ')}';
    Speaker.say(text, s.lang);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return FarmScaffold(
      appBar: AppBar(title: Text(s.t('result'))),
      body: SafeArea(
        child: Column(children: [
          const DemoBanner(),
          Expanded(child: _body(s)),
        ]),
      ),
    );
  }

  Widget _photoCard({Widget? overlay}) => ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: 190, width: double.infinity,
          child: Stack(fit: StackFit.expand, children: [Image.file(widget.photo, fit: BoxFit.cover), if (overlay != null) overlay]),
        ),
      );

  Widget _body(AppState s) {
    if (_loading) {
      return Center(
        child: Glass(
          radius: 32, padding: const EdgeInsets.fromLTRB(40, 28, 40, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const ScanLeaf(size: 190),
            const SizedBox(height: 18),
            Text(s.t('loading'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          ]),
        ),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.cloud_off, size: 56, color: C.muted),
          const SizedBox(height: 14),
          Text(s.t(_error == 'model' ? 'err_model' : 'err_net'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 20),
          BigButton(s.t('try_again'), icon: Icons.refresh, onTap: _run),
        ]),
      );
    }
    final d = _d!;
    return d.needsRetake ? _retake(s, d) : _found(s, d);
  }

  Widget _retake(AppState s, Diagnosis d) {
    Widget tip(String k) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            const CircleAvatar(radius: 16, backgroundColor: C.pale, child: Icon(Icons.check, size: 18, color: C.forest)),
            const SizedBox(width: 12),
            Expanded(child: Text(s.t(k), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
          ]),
        );
    return ListView(padding: const EdgeInsets.all(20), children: [
      _photoCard(),
      const SizedBox(height: 14),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.t('not_sure'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ConfidenceBar(d.confidence, color: C.amber),
          const SizedBox(height: 8),
          Text(s.t('no_guess'), style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600)),
        ]),
      ),
      const SizedBox(height: 16),
      Text(s.t('better_photo'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      tip('tip1'), tip('tip2'), tip('tip3'),
      const SizedBox(height: 16),
      BigButton(s.t('retake'), icon: Icons.photo_camera, onTap: () => Navigator.pop(context)),
      const SizedBox(height: 10),
      BigButton(s.t('choose_myself'), outlined: true, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CropScreen()))),
    ]);
  }

  Widget _found(AppState s, Diagnosis d) {
    final chosen = s.selectedCrop;
    final mismatch = chosen != null && chosen.toLowerCase() != d.crop.toLowerCase();
    final others = d.top3.skip(1).where((c) => c.confidence >= 0.01).toList();
    return ListView(padding: const EdgeInsets.all(20), children: [
      FadeSlideIn(index: 0, child: _photoCard(
        overlay: Align(
          alignment: Alignment.topLeft,
          child: Padding(padding: const EdgeInsets.all(12), child: Tag('${cropEmoji[d.crop] ?? ''} ${s.cropName(d.crop)}'.trim(), bg: Colors.black54, fg: Colors.white)),
        ),
      )),
      const SizedBox(height: 14),
      if (mismatch)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Panel(color: C.amberPale, child: Text(s.t('crop_mismatch').replaceFirst('{a}', s.cropName(chosen!)).replaceFirst('{b}', s.cropName(d.crop)), style: const TextStyle(fontWeight: FontWeight.w700))),
        ),
      FadeSlideIn(index: 1, child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(d.healthy ? s.t('healthy') : d.disease, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
            d.healthy ? Tag(s.t('healthy')) : Tag(s.t('disease_found'), bg: C.redPale, fg: C.red),
          ]),
          const SizedBox(height: 10),
          ConfidenceBar(d.confidence),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('${s.t('other_poss')}: ${others.map((c) => '${c.disease} ${(c.confidence * 100).round()}%').join(', ')}',
                style: const TextStyle(fontSize: 12, color: C.muted)),
          ],
        ]),
      )),
      const SizedBox(height: 12),
      FadeSlideIn(index: 2, child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(d.healthy ? s.t('healthy_msg') : s.t('what_to_do'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          if (!d.healthy) ...[
            const SizedBox(height: 10),
            if (d.steps.isEmpty)
              Text(s.t('no_advice'), style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600))
            else
              for (var i = 0; i < d.steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CircleAvatar(radius: 14, backgroundColor: C.forest, child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13))),
                    const SizedBox(width: 12),
                    Expanded(child: Text(d.steps[i], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.35))),
                  ]),
                ),
            if (d.sources.isNotEmpty) SourceChips(d.sources.map((e) => e.label).toList()),
          ],
        ]),
      )),
      const SizedBox(height: 16),
      FadeSlideIn(index: 3, child: Row(children: [
        SizedBox(width: 130, child: BigButton(s.t('listen'), icon: Icons.volume_up, outlined: true, onTap: () => _listen(d))),
        const SizedBox(width: 10),
        Expanded(
          child: BigButton(s.t('ask_q'), icon: Icons.chat_bubble_outline,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AskScreen(standalone: true, crop: d.crop, disease: d.healthy ? null : d.disease)))),
        ),
      ])),
    ]);
  }
}
