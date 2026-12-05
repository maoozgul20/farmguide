import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../state.dart';
import '../fx.dart';
import '../theme.dart';
import '../widgets.dart';
import 'ask.dart';
import 'crops.dart';
import 'result.dart';
import 'spray.dart';
import 'voice.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen();

  Future<void> _photo(BuildContext context, ImageSource src) async {
    try {
      final x = await ImagePicker().pickImage(source: src, maxWidth: 1600, imageQuality: 85);
      if (x == null || !context.mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => ResultScreen(photo: File(x.path))));
    } catch (_) {
      if (context.mounted) showError(context, 'err_net');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = s.t;
    final cropLabel = s.selectedCrop == null ? t('auto') : s.cropName(s.selectedCrop!);
    final cropIcon = s.selectedCrop == null
        ? const LeafIcon(size: 28, color: C.leaf)
        : Text(cropEmoji[s.selectedCrop!] ?? '🌿', style: const TextStyle(fontSize: 26));
    return SafeArea(
      child: Column(children: [
        const DemoBanner(),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 16), children: [
            FadeSlideIn(
              index: 0,
              child: Glass(
                radius: 30, padding: const EdgeInsets.all(16),
                child: Row(children: [
                  const AppLogo(size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.userName.isEmpty ? t('greeting') : '${t('greeting')}, ${s.userName}', style: const TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w700)),
                      Text(t('app_name'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: C.forest)),
                      Text(t('tagline'), style: const TextStyle(fontSize: 12, color: C.soil, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                  Loop(
                    seconds: 3.2,
                    builder: (_, v) => Transform.translate(
                      offset: Offset(0, -7 * v),
                      child: Transform.rotate(angle: (v - .5) * .3, child: const LeafIcon(size: 52, color: C.leaf)),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            FadeSlideIn(
              index: 1,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1F5A41), Color(0xFF173E30)]),
                  boxShadow: const [BoxShadow(color: Color(0x55173E30), blurRadius: 22, offset: Offset(0, 10))],
                ),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t('check_crop'), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 14),
                      Loop(
                        seconds: 1.6,
                        builder: (_, v) => Container(
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: C.amber.withOpacity(.25 + .35 * v), blurRadius: 10 + 16 * v, spreadRadius: 1 + 3 * v)]),
                          child: BigButton(t('take_photo'), icon: Icons.photo_camera, bg: C.amber, fg: C.dark, onTap: () => _photo(context, ImageSource.camera)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: () => _photo(context, ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, color: C.mint),
                        label: Text(t('from_gallery'), style: const TextStyle(color: C.mint, fontWeight: FontWeight.w700)),
                      ),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Loop(
                    seconds: 3.6,
                    builder: (_, v) => Transform.rotate(angle: (v - .5) * .35, alignment: Alignment.bottomCenter, child: const LeafIcon(size: 112, spots: true, color: Color(0xFF4C9A56))),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            FadeSlideIn(
              index: 2,
              child: Panel(
                onTap: () async {
                  final text = await showVoiceSheet(context, s.lang);
                  if (text != null && context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => AskScreen(standalone: true, initialQuestion: text)));
                },
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  const CircleAvatar(radius: 26, backgroundColor: C.amber, child: Icon(Icons.mic, color: C.dark, size: 28)),
                  const SizedBox(width: 14),
                  Expanded(child: Text(t('speak'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                  const WaveBars(),
                  const SizedBox(width: 6),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              index: 3,
              child: Panel(
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const CropScreen()));
                },
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  SizedBox(width: 34, child: Center(child: cropIcon)),
                  const SizedBox(width: 12),
                  Expanded(child: Text('${t('crop')}: $cropLabel', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                  const Icon(Icons.chevron_right, color: C.muted),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              index: 4,
              child: Panel(
                color: C.sunrise,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SprayScreen())),
                child: Row(children: [
                  Loop(
                    seconds: 14,
                    reverse: false,
                    builder: (_, v) => Transform.rotate(angle: v * 6.2832, child: const Icon(Icons.wb_sunny_rounded, color: C.amber, size: 38)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t('spray_title'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(s.cityName, style: const TextStyle(fontSize: 12, color: C.muted)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right, color: C.muted),
                ]),
              ),
            ),
            const SizedBox(height: 18),
            Text(t('recent'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (s.history.isEmpty)
              Text(t('no_history'), style: const TextStyle(color: C.muted))
            else
              for (final h in s.history.take(2)) HistoryTile(h),
          ]),
        ),
      ]),
    );
  }
}

class HistoryTile extends StatelessWidget {
  final HistoryItem item;
  const HistoryTile(this.item);
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final h = item;
    final d = h.at;
    final when = '${d.day}/${d.month}/${d.year}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Panel(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Container(
            width: 44, height: 44, alignment: Alignment.center,
            decoration: BoxDecoration(color: h.healthy ? C.pale : C.redPale, borderRadius: BorderRadius.circular(14)),
            child: Text(cropEmoji[h.crop] ?? '🌿', style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${s.cropName(h.crop)}: ${h.healthy ? s.t('healthy') : h.disease}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              Text(when, style: const TextStyle(fontSize: 12, color: C.muted)),
            ]),
          ),
          Text(h.healthy ? s.t('healthy') : s.t('needs_action'),
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: h.healthy ? C.leaf : C.red)),
        ]),
      ),
    );
  }
}
