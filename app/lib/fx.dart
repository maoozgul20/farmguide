import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'state.dart';
import 'theme.dart';

const _tau = math.pi * 2;

/// Runs a looping animation and calls [builder] with a value from 0 to 1.
/// Stops by itself when "Reduce motion" is on.
class Loop extends StatefulWidget {
  final double seconds;
  final bool reverse;
  final Widget Function(BuildContext context, double v) builder;
  const Loop({required this.builder, this.seconds = 3, this.reverse = true});
  @override
  State<Loop> createState() => _LoopState();
}

class _LoopState extends State<Loop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: (widget.seconds * 1000).round()), value: .5);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = Provider.of<AppState>(context).reduceMotion;
    if (reduce) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: widget.reverse);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: _c, builder: (ctx, _) => widget.builder(ctx, _c.value));
}

/// Frosted glass card: blur + soft white gradient + bright edge + shadow.
class Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius, blur, opacity;
  final Color? tint;
  const Glass({required this.child, this.padding = const EdgeInsets.all(16), this.radius = 22, this.blur = 8, this.opacity = .5, this.tint});
  @override
  Widget build(BuildContext context) {
    final t = tint ?? Colors.white;
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: const [BoxShadow(color: Color(0x14173E30), blurRadius: 18, offset: Offset(0, 8))]),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: r,
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [t.withOpacity(opacity + .18), t.withOpacity(opacity - .1)]),
              border: Border.all(color: Colors.white.withOpacity(.75), width: 1.2),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Shrinks a little while pressed and gives a light haptic tick.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const Pressable({required this.child, this.onTap});
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap!();
      },
      child: AnimatedScale(scale: _down ? .96 : 1, duration: const Duration(milliseconds: 110), curve: Curves.easeOut, child: widget.child),
    );
  }
}

/// Fades and slides a child up when it first appears. Later [index] = a little slower.
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int index;
  const FadeSlideIn({required this.child, this.index = 0});
  @override
  Widget build(BuildContext context) {
    final reduce = context.select<AppState, bool>((s) => s.reduceMotion);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? 1.0 : 0.0, end: 1.0),
      duration: Duration(milliseconds: reduce ? 0 : 380 + index * 90),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(opacity: v.clamp(0.0, 1.0), child: Transform.translate(offset: Offset(0, 26 * (1 - v)), child: c)),
      child: child,
    );
  }
}

/// Little sound bars that dance, used next to the microphone.
class WaveBars extends StatelessWidget {
  final Color color;
  const WaveBars({this.color = C.leaf});
  @override
  Widget build(BuildContext context) => Loop(
        seconds: 1.1,
        reverse: false,
        builder: (_, v) => Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
          for (var i = 0; i < 5; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 5, height: 10 + 22 * (0.5 + 0.5 * math.sin(_tau * v + i * 1.2)),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
            ),
        ]),
      );
}

/// Leaf with a scanning beam, shown while the photo is analysed.
class ScanLeaf extends StatelessWidget {
  final double size;
  const ScanLeaf({this.size = 180});
  @override
  Widget build(BuildContext context) => Loop(
        seconds: 1.8,
        builder: (_, v) => SizedBox(width: size * .8, height: size, child: CustomPaint(painter: _ScanPainter(v))),
      );
}

class _ScanPainter extends CustomPainter {
  final double v;
  _ScanPainter(this.v);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final pulse = .5 + .5 * math.sin(v * math.pi);
    c.drawCircle(Offset(w / 2, h / 2), w * (.55 + .12 * pulse), Paint()..color = C.mint.withOpacity(.18 + .18 * pulse));
    // leaf body
    final p = Path()
      ..moveTo(w * .5, 0)
      ..cubicTo(w * .82, h * .15, w * .95, h * .36, w * .85, h * .62)
      ..cubicTo(w * .78, h * .78, w * .6, h * .87, w * .5, h)
      ..cubicTo(w * .4, h * .87, w * .22, h * .78, w * .15, h * .62)
      ..cubicTo(w * .05, h * .36, w * .18, h * .15, w * .5, 0)
      ..close();
    c.drawPath(p, Paint()..color = const Color(0xFF4C9A56));
    c.drawLine(Offset(w * .5, h * .06), Offset(w * .5, h * .95), Paint()..color = C.forest..strokeWidth = w * .05..strokeCap = StrokeCap.round);
    // spots that glow when the beam passes
    final beamY = h * (.06 + .88 * v);
    for (final o in const [Offset(.4, .35), Offset(.63, .48), Offset(.45, .64)]) {
      final near = (1 - ((o.dy * h - beamY).abs() / (h * .25))).clamp(0.0, 1.0);
      c.drawCircle(Offset(w * o.dx, h * o.dy), w * (.1 + .05 * near), Paint()..color = Color.lerp(const Color(0xFFC8963C), const Color(0xFFFF6B4A), near)!);
      c.drawCircle(Offset(w * o.dx, h * o.dy), w * .065, Paint()..color = const Color(0xFF6B3E1C));
    }
    // beam
    c.save();
    c.clipPath(p);
    final band = Rect.fromLTWH(0, beamY - 26, w, 52);
    c.drawRect(band, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, C.amber.withOpacity(.55), Colors.transparent]).createShader(band));
    c.restore();
    c.drawLine(Offset(w * .03, beamY), Offset(w * .97, beamY), Paint()..color = C.amber.withOpacity(.5)..strokeWidth = 8..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    c.drawLine(Offset(w * .03, beamY), Offset(w * .97, beamY), Paint()..color = C.amber..strokeWidth = 3..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _ScanPainter old) => old.v != v;
}

/// The living farm behind every screen: sun, clouds, birds, hills, swaying crops and drifting leaves.
class FarmBackground extends StatefulWidget {
  const FarmBackground();
  @override
  State<FarmBackground> createState() => _FarmBackgroundState();
}

class _FarmBackgroundState extends State<FarmBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 48), value: .15);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = Provider.of<AppState>(context).reduceMotion;
    if (reduce) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(painter: _FarmPainter(_c)));
}

class _FarmPainter extends CustomPainter {
  final Animation<double> a;
  _FarmPainter(this.a) : super(repaint: a);

  void _leaf(Canvas c, Offset o, double len, double ang, Color col) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(ang);
    final p = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(len * .3, -len * .34, len, 0)
      ..quadraticBezierTo(len * .3, len * .34, 0, 0)
      ..close();
    c.drawPath(p, Paint()..color = col);
    c.restore();
  }

  Path _hill(double w, double h, double base, double amp, double phase) {
    final p = Path()..moveTo(0, h)..lineTo(0, base);
    for (double x = 0; x <= w; x += 10) {
      p.lineTo(x, base - amp * math.sin(x / w * _tau * 1.3 + phase));
    }
    p.lineTo(w, h);
    p.close();
    return p;
  }

  @override
  void paint(Canvas c, Size s) {
    final t = a.value;
    final w = s.width, h = s.height;
    final rect = Offset.zero & s;

    // sky
    c.drawRect(rect, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFA9DDE8), Color(0xFFFFF0C4), Color(0xFFE8F0C0)], stops: [0, .5, .8]).createShader(rect));

    // sun
    final sun = Offset(w * .78, h * .12);
    final glowR = 130 + 12 * math.sin(_tau * t * 4);
    c.drawCircle(sun, glowR, Paint()..shader = RadialGradient(colors: [const Color(0x99FFE9A0), const Color(0x00FFE9A0)]).createShader(Rect.fromCircle(center: sun, radius: glowR)));
    final ray = Paint()..color = const Color(0x66F6C54A)..strokeWidth = 3..strokeCap = StrokeCap.round;
    for (var i = 0; i < 14; i++) {
      final ang = _tau * (i / 14 + t);
      final r2 = 62 + 8 * math.sin(_tau * t * 6 + i);
      c.drawLine(sun + Offset(math.cos(ang) * 42, math.sin(ang) * 42), sun + Offset(math.cos(ang) * r2, math.sin(ang) * r2), ray);
    }
    c.drawCircle(sun, 34, Paint()..color = const Color(0xFFF6C54A));
    c.drawCircle(sun.translate(-6, -6), 20, Paint()..color = const Color(0x66FFFFFF));

    // clouds
    const bases = [.08, .5, .82];
    const speeds = [1, 2, 1];
    const ys = [.1, .2, .06];
    const scales = [1.0, .75, .55];
    final cloud = Paint()..color = const Color(0xCCFFFFFF);
    for (var i = 0; i < 3; i++) {
      final x = ((bases[i] + t * speeds[i]) % 1.0) * (w + 260) - 130;
      final y = h * ys[i];
      final k = scales[i];
      c.drawCircle(Offset(x, y), 22 * k, cloud);
      c.drawCircle(Offset(x + 24 * k, y - 11 * k), 28 * k, cloud);
      c.drawCircle(Offset(x + 52 * k, y), 22 * k, cloud);
      c.drawCircle(Offset(x + 26 * k, y + 7 * k), 24 * k, cloud);
    }

    // birds
    final bird = Paint()..color = const Color(0xAA14281F)..style = PaintingStyle.stroke..strokeWidth = 2..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final pos = (i * .33 + t * 2) % 1.0;
      final x = pos * (w + 80) - 40;
      final y = h * (.19 + .05 * i) + 10 * math.sin(_tau * pos * 2);
      final flap = math.sin(_tau * t * 60 + i);
      c.drawPath(Path()..moveTo(x - 10, y + flap * 4)..quadraticBezierTo(x - 5, y - 4, x, y)..quadraticBezierTo(x + 5, y - 4, x + 10, y + flap * 4), bird);
    }

    // hills
    c.drawPath(_hill(w, h, h * .60, 14, 0), Paint()..color = const Color(0xFFBBDCA2));
    c.drawPath(_hill(w, h, h * .68, 18, 2), Paint()..color = const Color(0xFF93C57C));
    c.drawPath(_hill(w, h, h * .75, 12, 4), Paint()..color = const Color(0xFF6DAB5B));

    // field + crop rows
    final field = Rect.fromLTWH(0, h * .79, w, h * .21);
    c.drawRect(field, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8B6B45), Color(0xFF6E5236)]).createShader(field));
    final row = Paint()..color = const Color(0xFF5BA34F)..strokeWidth = 7..strokeCap = StrokeCap.round;
    for (var i = -5; i <= 5; i++) {
      c.drawLine(Offset(w * .5 + i * 9, h * .79), Offset(w * .5 + i * w * .2, h), row);
    }

    // swaying crops
    final stalk = Paint()..color = const Color(0xFF2F7A47)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    for (var r = 0; r < 3; r++) {
      final sc = .7 + .25 * r;
      final y = h * (.86 + r * .05);
      for (var j = 0; j < 7; j++) {
        final x = w * ((j + .5 + (r % 2) * .5) / 7);
        final sway = 6 * sc * math.sin(_tau * t * 3 + j * .8 + r);
        stalk.strokeWidth = 3 * sc;
        final top = Offset(x + sway, y - 36 * sc);
        c.drawPath(Path()..moveTo(x, y)..quadraticBezierTo(x, y - 20 * sc, top.dx, top.dy), stalk);
        final lean = sway * .04;
        _leaf(c, top, 18 * sc, -.5 + lean, const Color(0xFF3F9A4F));
        _leaf(c, top, 18 * sc, -2.64 + lean, const Color(0xFF4DAA55));
        _leaf(c, Offset(x + sway * .45, y - 18 * sc), 13 * sc, -.2 + lean, const Color(0xFF3F9A4F));
      }
    }

    // drifting leaves
    for (var i = 0; i < 7; i++) {
      final pos = (i / 7 + t * 3) % 1.0;
      final x = w * (1.05 - 1.1 * pos) + 24 * math.sin(_tau * (pos * 2 + i * .3));
      final y = h * (-.05 + .95 * pos);
      _leaf(c, Offset(x, y), 10 + (i % 3) * 3, _tau * pos * 1.5 + i, i.isEven ? const Color(0x883F9A4F) : const Color(0x99E8B94F));
    }
  }

  @override
  bool shouldRepaint(covariant _FarmPainter old) => false;
}
