import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../state.dart';
import '../fx.dart';
import '../theme.dart';
import '../widgets.dart';

class CropScreen extends StatefulWidget {
  const CropScreen();
  @override
  State<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<CropScreen> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = cropList.where((e) => e.key.toLowerCase().contains(_q.toLowerCase()) || e.value.contains(_q)).toList();
    return FarmScaffold(
      appBar: AppBar(title: Text(s.t('which_crop'))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Column(children: [
            TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search), hintText: s.t('search_crop'), filled: true, fillColor: Colors.white70,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.line)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.line)),
              ),
            ),
            const SizedBox(height: 12),
            BigButton(s.t('auto_crop'), icon: Icons.auto_awesome, onTap: () { s.setCrop(null); Navigator.pop(context); }),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.count(
                crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.9,
                children: [
                  for (var i = 0; i < list.length; i++)
                    FadeSlideIn(
                      index: i ~/ 3,
                      child: Pressable(
                        onTap: () { s.setCrop(list[i].key); Navigator.pop(context); },
                        child: Glass(
                          radius: 22, padding: const EdgeInsets.all(8), tint: s.selectedCrop == list[i].key ? C.sunrise : null, opacity: s.selectedCrop == list[i].key ? .75 : .5,
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Loop(
                              seconds: 2.4 + (i % 4) * .3,
                              builder: (_, v) => Transform.translate(
                                offset: Offset(0, -3 * v),
                                child: Container(
                                  width: 50, height: 50, alignment: Alignment.center,
                                  decoration: BoxDecoration(color: Colors.white.withOpacity(.7), shape: BoxShape.circle),
                                  child: Text(cropEmoji[list[i].key] ?? '🌿', style: const TextStyle(fontSize: 28)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(list[i].key, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                            Text(list[i].value, style: GoogleFonts.notoNastaliqUrdu(fontSize: 13, color: C.muted, height: 1.6)),
                          ]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Text(s.t('crop_note'), style: const TextStyle(fontSize: 12, color: C.muted), textAlign: TextAlign.center),
          ]),
        ),
      ),
    );
  }
}
