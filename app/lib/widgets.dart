import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config.dart';
import 'fx.dart';
import 'state.dart';
import 'theme.dart';

class LeafPainter extends CustomPainter {
  final Color color, vein;
  final bool spots;
  LeafPainter({this.color = C.mint, this.vein = C.forest, this.spots = false});
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final p = Path()
      ..moveTo(w * .5, 0)
      ..cubicTo(w * .82, h * .15, w * .95, h * .36, w * .85, h * .62)
      ..cubicTo(w * .78, h * .78, w * .6, h * .87, w * .5, h)
      ..cubicTo(w * .4, h * .87, w * .22, h * .78, w * .15, h * .62)
      ..cubicTo(w * .05, h * .36, w * .18, h * .15, w * .5, 0)
      ..close();
    c.drawPath(p, Paint()..color = color);
    c.drawLine(Offset(w * .5, h * .06), Offset(w * .5, h * .95), Paint()..color = vein..strokeWidth = w * .05..strokeCap = StrokeCap.round);
    if (spots) {
      final ring = Paint()..color = const Color(0xFFC8963C);
      final dot = Paint()..color = const Color(0xFF6B3E1C);
      for (final o in [Offset(.4, .35), Offset(.63, .48), Offset(.45, .64)]) {
        c.drawCircle(Offset(w * o.dx, h * o.dy), w * .1, ring);
        c.drawCircle(Offset(w * o.dx, h * o.dy), w * .065, dot);
      }
    }
  }
  @override
  bool shouldRepaint(covariant LeafPainter old) => false;
}

class LeafIcon extends StatelessWidget {
  final double size;
  final bool spots;
  final Color color;
  const LeafIcon({this.size = 32, this.spots = false, this.color = C.mint});
  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size * .6, height: size, child: CustomPaint(painter: LeafPainter(color: color, spots: spots)));
}

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({this.size = 44});
  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size, alignment: Alignment.center,
        decoration: BoxDecoration(color: C.forest, borderRadius: BorderRadius.circular(size * .3)),
        child: LeafIcon(size: size * .55),
      );
}

/// Big, easy-to-tap button (at least 56 px high). Gradient, soft shadow, shrinks when pressed.
class BigButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color bg, fg;
  final bool outlined;
  const BigButton(this.label, {this.icon, this.onTap, this.bg = C.forest, this.fg = Colors.white, this.outlined = false});
  @override
  Widget build(BuildContext context) {
    final color = outlined ? C.forest : fg;
    final r = BorderRadius.circular(18);
    final row = Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.max, children: [
      if (icon != null) ...[Icon(icon, color: color, size: 24), const SizedBox(width: 10)],
      Flexible(child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 16))),
    ]);
    return Semantics(
      button: true, label: label,
      child: Pressable(
        onTap: onTap,
        child: outlined
            ? Glass(
                radius: 18, blur: 6, opacity: .45, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 28), child: row),
              )
            : Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: r,
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(bg, Colors.white, .18)!, bg]),
                  boxShadow: [BoxShadow(color: bg.withOpacity(.35), blurRadius: 14, offset: const Offset(0, 6))],
                ),
                child: row,
              ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;
  const Panel({required this.child, this.padding = const EdgeInsets.all(16), this.color, this.onTap});
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: SizedBox(width: double.infinity, child: Glass(padding: padding, tint: color, child: child)),
      );
}

class Tag extends StatelessWidget {
  final String text;
  final Color bg, fg;
  const Tag(this.text, {this.bg = C.pale, this.fg = C.forest});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
        child: Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12)),
      );
}

class ConfidenceBar extends StatelessWidget {
  final double value;
  final Color color;
  const ConfidenceBar(this.value, {this.color = C.leaf});
  @override
  Widget build(BuildContext context) {
    final sure = context.tx('sure');
    final target = value.clamp(0.0, 1.0).toDouble();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: target),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Row(children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: v, minHeight: 12, backgroundColor: Colors.white54, valueColor: AlwaysStoppedAnimation(color)),
          ),
        ),
        const SizedBox(width: 12),
        Text('${(v * 100).round()}% $sure', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
      ]),
    );
  }
}

class DemoBanner extends StatelessWidget {
  const DemoBanner();
  @override
  Widget build(BuildContext context) {
    if (!demoMode) return const SizedBox.shrink();
    return Container(
      width: double.infinity, color: C.amber, padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Text(context.tx('demo'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: C.dark)),
    );
  }
}

class SourceChips extends StatelessWidget {
  final List<String> labels;
  const SourceChips(this.labels);
  @override
  Widget build(BuildContext context) {
    final src = context.tx('source');
    return Wrap(spacing: 8, runSpacing: 6, children: [for (final l in labels) Tag('$src: $l')]);
  }
}

Future<void> showError(BuildContext context, String key) async {
  final m = ScaffoldMessenger.of(context);
  final msg = context.read<AppState>().t(key);
  m.showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}


/// Transparent scaffold: the living farm is drawn once, behind the whole app (see main.dart).
class FarmScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  const FarmScaffold({this.appBar, required this.body, this.bottomNavigationBar});
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: Colors.transparent, appBar: appBar, body: body, bottomNavigationBar: bottomNavigationBar);
}

const cropEmoji = <String, String>{
  'Tomato': '🍅', 'Potato': '🥔', 'Maize': '🌽', 'Pepper': '🌶️', 'Apple': '🍎', 'Grape': '🍇', 'Peach': '🍑',
  'Orange': '🍊', 'Strawberry': '🍓', 'Squash': '🎃', 'Soybean': '🫘', 'Cherry': '🍒', 'Blueberry': '🫐', 'Raspberry': '🍓',
};
