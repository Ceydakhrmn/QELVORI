import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// What the fox is doing, driven by the sign-in form.
@immutable
class FoxPose {
  const FoxPose({this.lookX = 0, this.lookY = 0, this.cover = 0, this.peek = 0, this.mood = 0});

  /// Where the eyes look, from -1 (left/up) to 1 (right/down).
  final double lookX;
  final double lookY;

  /// 1 when both paws cover the eyes (typing a password).
  final double cover;

  /// 1 when one paw is lowered to peek (the password is shown).
  final double peek;

  /// -1 sad, 0 calm, 1 happy.
  final double mood;

  static const idle = FoxPose();

  FoxPose copyWith({double? lookX, double? lookY, double? cover, double? peek, double? mood}) => FoxPose(
    lookX: lookX ?? this.lookX,
    lookY: lookY ?? this.lookY,
    cover: cover ?? this.cover,
    peek: peek ?? this.peek,
    mood: mood ?? this.mood,
  );

  @override
  bool operator ==(Object other) =>
      other is FoxPose &&
      other.lookX == lookX &&
      other.lookY == lookY &&
      other.cover == cover &&
      other.peek == peek &&
      other.mood == mood;

  @override
  int get hashCode => Object.hash(lookX, lookY, cover, peek, mood);
}

/// QELVORI's fox. It follows the email being typed, hides its eyes during the password,
/// peeks when the password is shown, and is happy or sad about the result.
class FoxMascot extends StatefulWidget {
  const FoxMascot({
    super.key,
    required this.pose,
    this.size = 200,
    this.shakeKey = 0,
    this.card,
    this.cardOverlap = 26,
  });

  final FoxPose pose;
  final double size;

  /// A card placed over the fox's chest; the resting paws hold on to its top edge, in front of it.
  final Widget? card;

  /// How far the card reaches up over the fox.
  final double cardOverlap;

  /// Changing it shakes the head once, e.g. after a failed sign-in.
  final int shakeKey;

  @override
  State<FoxMascot> createState() => _FoxMascotState();
}

class _FoxMascotState extends State<FoxMascot> with TickerProviderStateMixin {
  late final _pose = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
  late final _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 160));
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  // one slow breath, then a short pause before the next
  late final _breath = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));
  Timer? _breathTimer;
  late FoxPose _from = widget.pose;
  late FoxPose _to = widget.pose;
  Timer? _blinkTimer;
  final _random = math.Random();

  @override
  void initState() {
    super.initState();
    _pose.value = 1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
        _scheduleBlink();
        _scheduleBreath();
      }
    });
  }

  void _scheduleBlink() {
    _blinkTimer = Timer(Duration(milliseconds: 3000 + _random.nextInt(1000)), () async {
      if (!mounted) {
        return;
      }
      await _blink.forward(from: 0);
      if (mounted) {
        await _blink.reverse();
        _scheduleBlink();
      }
    });
  }

  void _scheduleBreath() {
    _breathTimer = Timer(const Duration(milliseconds: 900), () async {
      if (!mounted) {
        return;
      }
      await _breath.forward(from: 0);
      if (mounted) {
        _scheduleBreath();
      }
    });
  }

  @override
  void didUpdateWidget(FoxMascot old) {
    super.didUpdateWidget(old);
    if (old.pose != widget.pose) {
      _from = _current;
      _to = widget.pose;
      _pose.forward(from: 0);
    }
    if (old.shakeKey != widget.shakeKey) {
      _shake.forward(from: 0);
    }
  }

  FoxPose get _current {
    final t = Curves.easeOutCubic.transform(_pose.value);
    double lerp(double a, double b) => a + (b - a) * t;
    return FoxPose(
      lookX: lerp(_from.lookX, _to.lookX),
      lookY: lerp(_from.lookY, _to.lookY),
      cover: lerp(_from.cover, _to.cover),
      peek: lerp(_from.peek, _to.peek),
      mood: lerp(_from.mood, _to.mood),
    );
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _breathTimer?.cancel();
    _pose.dispose();
    _blink.dispose();
    _shake.dispose();
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = switch (widget.pose) {
      FoxPose(cover: > 0.5, peek: > 0.5) => 'The fox is peeking',
      FoxPose(cover: > 0.5) => 'The fox is covering its eyes',
      FoxPose(mood: > 0.5) => 'The fox is happy',
      FoxPose(mood: < -0.5) => 'The fox is sad',
      _ => 'The QELVORI fox',
    };
    final height = widget.size * 0.85;
    return AnimatedBuilder(
      animation: Listenable.merge([_pose, _blink, _shake, _breath]),
      child: widget.card,
      builder: (context, card) {
        // a damped side-to-side shake
        final s = _shake.value;
        final shake = s == 0 || s == 1 ? 0.0 : math.sin(s * math.pi * 6) * (1 - s) * 10;
        // in and out: 0 → 1 → 0
        final breath = math.sin(_breath.value * math.pi);
        final pose = _current;
        final fox = Semantics(
          label: label,
          image: true,
          child: SizedBox(
            width: widget.size,
            height: height,
            // resting paws sit below the box; clipping keeps them from spilling onto what follows
            child: ClipRect(
              child: Transform.translate(
                offset: Offset(shake, 0),
                child: CustomPaint(
                  painter: FoxPainter(
                    pose: pose,
                    blink: _blink.value,
                    breath: breath,
                    layer: card == null ? FoxLayer.all : FoxLayer.back,
                    edgeY: card == null ? null : (height - widget.cardOverlap) / widget.size * 200,
                  ),
                ),
              ),
            ),
          ),
        );
        if (card == null) {
          return fox;
        }
        // fox, then the card over its chest, then the paws over the card's edge
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: fox),
                Transform.translate(offset: Offset(0, -widget.cardOverlap), child: card),
              ],
            ),
            IgnorePointer(
              child: SizedBox(
                width: widget.size,
                height: height + 40,
                child: CustomPaint(
                  painter: FoxPainter(
                    pose: pose,
                    layer: FoxLayer.front,
                    edgeY: (height - widget.cardOverlap) / widget.size * 200,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Which part of the fox a [FoxPainter] draws. Split in two, the paws can sit in front of the
/// sign-in card while the rest of the fox stays behind it.
enum FoxLayer { all, back, front }

/// Draws a red fox on a 200 × 170 grid, scaled to the canvas width: layered warm fur, soft
/// rounded ears with fluffy insides, amber eyes with catchlights, a wet nose and dark "stocking" paws.
class FoxPainter extends CustomPainter {
  FoxPainter({required this.pose, this.blink = 0, this.breath = 0, this.layer = FoxLayer.all, this.edgeY});

  final FoxPose pose;
  final double blink;

  /// 0 to 1: how far the chest has risen in the current breath while the fox is idle.
  final double breath;
  final FoxLayer layer;

  /// Where the card's top edge is, in grid units; the resting paws hold on to it.
  /// Without a card the paws rest out of sight below the fox.
  final double? edgeY;

  static const furLight = Color(0xFFF59A55);
  static const fur = Color(0xFFE2692B);
  static const furDeep = Color(0xFFB4481B);
  static const cream = Color(0xFFFFF8F1);
  static const creamShade = Color(0xFFEADBCB);
  static const black = Color(0xFF231712);
  static const sock = Color(0xFF2E211B);
  static const sockLight = Color(0xFF4E3A30);
  static const amber = Color(0xFFE7A23A);
  static const amberDeep = Color(0xFF9C5A16);
  static const tongue = Color(0xFFE77A86);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 200;
    canvas.save();
    canvas.scale(scale);

    final happy = pose.mood.clamp(0.0, 1.0);
    final sad = (-pose.mood).clamp(0.0, 1.0);
    final cover = pose.cover.clamp(0.0, 1.0);
    final left = cover;
    final right = cover * (1 - 0.6 * pose.peek.clamp(0.0, 1.0));
    final edge = edgeY ?? 196;

    if (layer != FoxLayer.front) {
      canvas.save();
      // breathing: the chest swells from the bottom, the head rises with it
      canvas.translate(100, 170);
      canvas.scale(1 + 0.008 * breath, 1 + 0.014 * breath);
      canvas.translate(-100, -170 - 1.2 * breath - 5 * happy);
      _body(canvas);
      _ear(canvas, left: true, sad: sad);
      _ear(canvas, left: false, sad: sad);
      _head(canvas);
      _eyes(canvas, happy: happy, sad: sad);
      _nose(canvas);
      _mouth(canvas, happy: happy, sad: sad);
      canvas.restore();
      _foreleg(canvas, restX: 66, eyeX: 79, edge: edge, amount: left, flip: false);
      _foreleg(canvas, restX: 134, eyeX: 121, edge: edge, amount: right, flip: true);
    }
    if (layer != FoxLayer.back) {
      _paw(canvas, restX: 66, eyeX: 79, edge: edge, amount: left, flip: false);
      _paw(canvas, restX: 134, eyeX: 121, edge: edge, amount: right, flip: true);
    }
    canvas.restore();
  }

  Paint _fill(Color color) => Paint()
    ..color = color
    ..isAntiAlias = true;

  Paint _gradient(Gradient gradient, Rect rect) => Paint()
    ..shader = gradient.createShader(rect)
    ..isAntiAlias = true;

  /// A tufted edge: a zigzag of small fur points between [from] and [to].
  void _tufts(Path path, Offset from, Offset to, {int count = 4, double depth = 6}) {
    final dir = to - from;
    final normal = Offset(dir.dy, -dir.dx) / dir.distance;
    for (var i = 1; i <= count; i++) {
      final mid = from + dir * ((i - 0.5) / count);
      final end = from + dir * (i / count);
      path.quadraticBezierTo(mid.dx + normal.dx * depth, mid.dy + normal.dy * depth, end.dx, end.dy);
    }
  }

  void _body(Canvas canvas) {
    // shoulders
    final shoulders = RRect.fromLTRBR(40, 124, 160, 210, const Radius.circular(46));
    canvas.drawRRect(
      shoulders,
      _gradient(
        const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [fur, furDeep]),
        shoulders.outerRect,
      ),
    );
    // fluffy white chest
    final chest = Path()..moveTo(64, 132);
    _tufts(chest, const Offset(64, 132), const Offset(84, 176), count: 3, depth: -5);
    chest.lineTo(116, 176);
    _tufts(chest, const Offset(116, 176), const Offset(136, 132), count: 3, depth: -5);
    chest.close();
    canvas.drawPath(
      chest,
      _gradient(
        const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [cream, creamShade]),
        const Rect.fromLTRB(64, 132, 136, 176),
      ),
    );
  }

  void _ear(Canvas canvas, {required bool left, required double sad}) {
    final dir = left ? -1.0 : 1.0;
    canvas.save();
    canvas.translate(100 + dir * 36, 58);
    canvas.rotate(dir * (0.14 + 0.6 * sad));

    // a broad base narrowing to a softly rounded tip
    final outer = Path()
      ..moveTo(-dir * 12, 12)
      ..cubicTo(-dir * 6, -14, dir * 4, -40, dir * 11, -50)
      ..quadraticBezierTo(dir * 15, -55, dir * 19, -49)
      ..cubicTo(dir * 30, -30, dir * 38, -8, dir * 38, 12)
      ..close();
    canvas.drawPath(
      outer,
      _gradient(
        const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [fur, furDeep, Color(0xFF5A2A16), Color(0xFF2A1A14)],
          stops: [0, 0.45, 0.68, 0.85],
        ),
        const Rect.fromLTRB(-40, -55, 40, 12),
      ),
    );
    // inner ear: dark and deep, with cream fluff in soft layers
    final inner = Path()
      ..moveTo(dir * 0, 10)
      ..cubicTo(dir * 3, -10, dir * 8, -28, dir * 13, -38)
      ..quadraticBezierTo(dir * 16, -40, dir * 18, -36)
      ..cubicTo(dir * 25, -20, dir * 29, -4, dir * 28, 10)
      ..close();
    canvas.drawPath(
      inner,
      _gradient(
        const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A1A14), Color(0xFF4A2C20)],
        ),
        const Rect.fromLTRB(-30, -40, 30, 10),
      ),
    );
    canvas.save();
    canvas.clipPath(inner);
    for (final (y, w, h, alpha) in [(6.0, 30.0, 22.0, 0.9), (-6.0, 24.0, 20.0, 0.55), (-17.0, 16.0, 16.0, 0.3)]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(dir * 14, y), width: w, height: h),
        Paint()
          ..color = cream.withValues(alpha: alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.restore();
    // a few long wisps curling out of the ear
    final wisp = Paint()
      ..color = cream.withValues(alpha: 0.75)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final (x, len, bend) in [(6.0, 18.0, 4.0), (12.0, 24.0, -3.0), (18.0, 20.0, 3.0), (23.0, 14.0, -2.0)]) {
      canvas.drawPath(
        Path()
          ..moveTo(dir * x, 10)
          ..quadraticBezierTo(dir * (x + bend), 10 - len * 0.6, dir * (x + 3), 10 - len),
        wisp,
      );
    }
    canvas.restore();
  }

  Path get _headShape {
    final head = Path()..moveTo(100, 36);
    head.cubicTo(128, 36, 150, 50, 160, 72);
    head.cubicTo(166, 84, 172, 92, 178, 98);
    // cheek ruff on the right: long tufts sweeping out and down
    _tufts(head, const Offset(178, 98), const Offset(194, 122), count: 3, depth: 6);
    _tufts(head, const Offset(194, 122), const Offset(170, 128), count: 2, depth: 5);
    head.cubicTo(150, 134, 130, 142, 116, 150);
    head.quadraticBezierTo(100, 158, 84, 150);
    head.cubicTo(70, 142, 50, 134, 30, 128);
    _tufts(head, const Offset(30, 128), const Offset(6, 122), count: 2, depth: 5);
    _tufts(head, const Offset(6, 122), const Offset(22, 98), count: 3, depth: 6);
    head.cubicTo(28, 92, 34, 84, 40, 72);
    head.cubicTo(50, 50, 72, 36, 100, 36);
    head.close();
    return head;
  }

  /// Short strands of fur combed outward from the middle of the face, in a fixed pattern.
  void _furTexture(Canvas canvas, Path clip) {
    final random = math.Random(7);
    final dark = Paint()
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.save();
    canvas.clipPath(clip);
    for (var i = 0; i < 160; i++) {
      final p = Offset(10 + random.nextDouble() * 180, 36 + random.nextDouble() * 120);
      // fur grows away from the nose, a little upward on the forehead
      final away = p - const Offset(100, 120);
      final dir = away.distance == 0 ? const Offset(0, -1) : away / away.distance;
      final len = 3 + random.nextDouble() * 4;
      final light = random.nextBool();
      dark.color = (light ? furLight : furDeep).withValues(alpha: light ? 0.16 : 0.12);
      canvas.drawLine(p, p + dir * len, dark);
    }
    canvas.restore();
  }

  void _head(Canvas canvas) {
    final head = _headShape;
    // ambient occlusion: the head shades the chest just under the chin
    canvas.drawPath(
      head.shift(const Offset(0, 6)),
      Paint()
        ..color = const Color(0xFF5A2A16).withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawOval(
      const Rect.fromLTRB(70, 146, 130, 168),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      head,
      _gradient(
        const RadialGradient(
          center: Alignment(-0.15, -0.5),
          radius: 0.95,
          colors: [Color(0xFFF8A863), furLight, fur, furDeep],
          stops: [0, 0.3, 0.65, 1],
        ),
        const Rect.fromLTRB(14, 34, 186, 152),
      ),
    );

    _furTexture(canvas, head);

    // white cheeks, upper lip and chin: starts under the eyes and runs out into the cheek ruffs
    final muzzle = Path()..moveTo(14, 118);
    muzzle.cubicTo(36, 104, 62, 102, 84, 108);
    muzzle.quadraticBezierTo(100, 112, 116, 108);
    muzzle.cubicTo(138, 102, 164, 104, 186, 118);
    _tufts(muzzle, const Offset(186, 118), const Offset(168, 128), count: 2, depth: 4);
    muzzle.cubicTo(148, 134, 130, 142, 116, 150);
    muzzle.quadraticBezierTo(100, 158, 84, 150);
    muzzle.cubicTo(70, 142, 52, 134, 32, 128);
    _tufts(muzzle, const Offset(32, 128), const Offset(14, 118), count: 2, depth: 4);
    muzzle.close();
    // drawn twice: a blurred pass softens where the white fur meets the orange
    canvas.drawPath(
      muzzle,
      Paint()
        ..color = cream.withValues(alpha: 0.8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    canvas.drawPath(
      muzzle,
      _gradient(
        const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [cream, Color(0xFFF6ECE1), creamShade],
          stops: [0, 0.6, 1],
        ),
        const Rect.fromLTRB(14, 102, 186, 156),
      ),
    );
    // the orange snout narrowing down to the nose
    final bridge = Path()
      ..moveTo(84, 74)
      ..quadraticBezierTo(100, 68, 116, 74)
      ..quadraticBezierTo(112, 98, 108, 112)
      ..quadraticBezierTo(100, 116, 92, 112)
      ..quadraticBezierTo(88, 98, 84, 74)
      ..close();
    canvas.drawPath(
      bridge,
      _gradient(
        const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x33F59A55), Color(0xCCF59A55)],
        ),
        const Rect.fromLTRB(84, 68, 116, 116),
      ),
    );
    // shadow along both sides of the snout gives it depth
    for (final dir in [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(100 + dir * 13, 80)
          ..quadraticBezierTo(100 + dir * 11, 98, 100 + dir * 8, 110),
        Paint()
          ..color = furDeep.withValues(alpha: 0.3)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
    // darker fur around the eyes, like a soft mask
    for (final dir in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(100 + dir * 23, 91), width: 34, height: 22),
        Paint()
          ..color = furDeep.withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    // the lower sides of the face turn away from the light
    canvas.save();
    canvas.clipPath(head);
    for (final dir in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(100 + dir * 74, 112), width: 50, height: 60),
        Paint()
          ..color = furDeep.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
    canvas.restore();
    // a lighter sheen on the forehead
    canvas.drawOval(
      const Rect.fromLTRB(78, 44, 122, 62),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
  }

  void _eyes(Canvas canvas, {required double happy, required double sad}) {
    final openness = (1 - blink) * (1 - 0.9 * happy);
    for (final left in [true, false]) {
      final dir = left ? -1.0 : 1.0;
      final center = Offset(100 + dir * 22, 90);

      // dark tear line running from the inner corner, typical of foxes
      canvas.drawPath(
        Path()
          ..moveTo(center.dx - dir * 9, center.dy + 4)
          ..quadraticBezierTo(center.dx - dir * 11, center.dy + 11, center.dx - dir * 14, center.dy + 17),
        Paint()
          ..color = const Color(0xFF5A2E1A).withValues(alpha: 0.32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );

      if (openness < 0.18) {
        // closed: a curved lash line (a smile when happy)
        canvas.drawArc(
          Rect.fromCenter(center: center + const Offset(0, 2), width: 20, height: 12),
          math.pi * 1.08,
          math.pi * 0.84,
          false,
          Paint()
            ..color = black
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke,
        );
        continue;
      }

      // almond shape, outer corner slightly higher; the inner end drops when sad
      final h = 10.0 * openness;
      final almond = Path()
        ..moveTo(center.dx - dir * 11, center.dy + 1 - 2 * sad)
        ..quadraticBezierTo(center.dx, center.dy - h - 3, center.dx + dir * 11, center.dy - 2 + 3 * sad)
        ..quadraticBezierTo(center.dx, center.dy + h + 2, center.dx - dir * 11, center.dy + 1 - 2 * sad)
        ..close();
      // the eye sits in a soft dark socket instead of a hard black outline
      canvas.drawPath(
        almond,
        Paint()
          ..color = const Color(0xFF2A1810)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
      );
      canvas.drawPath(almond, _fill(const Color(0xFF2A1810)));
      canvas.save();
      canvas.clipPath(almond);
      // the almond clips the iris, so at the ends it slides into the corner of the eye
      final iris = center + Offset(pose.lookX * 6, pose.lookY * 3.5);
      // depth: a bright ring around the pupil fading to a dark rim, lit from below
      canvas.drawCircle(
        iris,
        7.8,
        _gradient(
          const RadialGradient(
            center: Alignment(0, 0.25),
            colors: [Color(0xFFFFD27A), amber, amberDeep, Color(0xFF5E330C)],
            stops: [0.15, 0.45, 0.85, 1],
          ),
          Rect.fromCircle(center: iris, radius: 7.8),
        ),
      );
      canvas.drawOval(
        Rect.fromCenter(center: iris, width: 4, height: 9),
        Paint()
          ..color = const Color(0xFF120A06)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.5),
      );
      // the upper lid shades the top of the eye
      canvas.drawRect(
        Rect.fromLTRB(center.dx - 12, center.dy - h - 4, center.dx + 12, center.dy - h + 3),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      // catchlights: a big soft one and a small sharp one
      canvas.drawCircle(iris + const Offset(-2.4, -2.8), 2.2, _fill(Colors.white.withValues(alpha: 0.95)));
      canvas.drawCircle(iris + const Offset(2.8, 2.6), 1, _fill(Colors.white.withValues(alpha: 0.7)));
      canvas.restore();
      // a thin, soft rim
      canvas.drawPath(
        almond,
        Paint()
          ..color = const Color(0xFF2A1810).withValues(alpha: 0.8)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke,
      );
    }
  }

  void _nose(Canvas canvas) {
    final nose = Path()
      ..moveTo(90, 113)
      ..quadraticBezierTo(100, 107, 110, 113)
      ..quadraticBezierTo(108, 121, 100, 123)
      ..quadraticBezierTo(92, 121, 90, 113)
      ..close();
    canvas.drawPath(
      nose,
      _gradient(
        const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4A3830), black],
        ),
        const Rect.fromLTRB(90, 107, 110, 123),
      ),
    );
    // nostrils
    for (final dir in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(100 + dir * 4, 117), width: 3.4, height: 2),
        _fill(Colors.black.withValues(alpha: 0.6)),
      );
    }
    // wet shine: a soft glow with a bright spot, and a faint rim of light underneath
    canvas.drawOval(
      const Rect.fromLTRB(93, 109.5, 103, 115),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
    canvas.drawOval(const Rect.fromLTRB(95, 110.5, 99.5, 112.8), _fill(Colors.white.withValues(alpha: 0.85)));
    canvas.drawPath(
      Path()
        ..moveTo(95, 121.5)
        ..quadraticBezierTo(100, 123.5, 105, 121.5),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );
  }

  void _mouth(Canvas canvas, {required double happy, required double sad}) {
    final line = Paint()
      ..color = const Color(0xFF3A2620)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(100, 123), const Offset(100, 128), line);
    final curve = 3 + 5 * happy - 8 * sad;
    final mouth = Path()
      ..moveTo(89, 128 + 2 * sad)
      ..quadraticBezierTo(94.5, 128 + curve, 100, 128)
      ..quadraticBezierTo(105.5, 128 + curve, 111, 128 + 2 * sad);
    canvas.drawPath(mouth, line);
    if (happy > 0.3) {
      // a small open mouth with the tongue showing
      canvas.drawPath(
        Path()
          ..moveTo(95, 130)
          ..quadraticBezierTo(100, 130 + 9 * happy, 105, 130)
          ..close(),
        _fill(tongue.withValues(alpha: happy)),
      );
    }
    // whisker dots
    for (final (x, y) in [(84.0, 121.0), (80.0, 125.0), (116.0, 121.0), (120.0, 125.0)]) {
      canvas.drawCircle(Offset(x, y), 0.9, _fill(const Color(0xFF8A6A5A)));
    }
  }

  /// Where a paw is: holding the card edge at rest, over an eye when [amount] is 1.
  Offset _pawCenter(double restX, double eyeX, double edge, double amount) =>
      Offset(restX + (eyeX - restX) * amount, edge + (86 - edge) * amount);

  /// The foreleg between the card edge and a raised paw: orange fur turning into a black stocking.
  void _foreleg(
    Canvas canvas, {
    required double restX,
    required double eyeX,
    required double edge,
    required double amount,
    required bool flip,
  }) {
    if (amount < 0.02) {
      return;
    }
    final paw = _pawCenter(restX, eyeX, edge, amount);
    final base = Offset(restX + (flip ? 6 : -6), edge + 40);
    final along = paw - base;
    final normal = Offset(-along.dy, along.dx) / along.distance;
    final leg = Path()
      ..moveTo(base.dx + normal.dx * 15, base.dy + normal.dy * 15)
      ..quadraticBezierTo(
        (base.dx + paw.dx) / 2 + normal.dx * 14,
        (base.dy + paw.dy) / 2 + normal.dy * 14,
        paw.dx + normal.dx * 12,
        paw.dy + normal.dy * 12,
      )
      ..lineTo(paw.dx - normal.dx * 12, paw.dy - normal.dy * 12)
      ..quadraticBezierTo(
        (base.dx + paw.dx) / 2 - normal.dx * 14,
        (base.dy + paw.dy) / 2 - normal.dy * 14,
        base.dx - normal.dx * 15,
        base.dy - normal.dy * 15,
      )
      ..close();
    canvas.drawPath(
      leg.shift(const Offset(0, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      leg,
      _gradient(
        LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [sock, sock, furDeep, fur],
          stops: const [0, 0.45, 0.8, 1],
        ),
        Rect.fromPoints(paw, base).inflate(16),
      ),
    );
  }

  /// A furry paw with three toes. At rest the toes curl over the card edge; raised, they point up.
  void _paw(
    Canvas canvas, {
    required double restX,
    required double eyeX,
    required double edge,
    required double amount,
    required bool flip,
  }) {
    final c = _pawCenter(restX, eyeX, edge, amount);
    final up = amount >= 0.5;
    // raised paws are bigger: they are closer to us
    final w = 32 + 4 * amount;
    final h = 30 + 8 * amount;
    final toeEdge = up ? c.dy - h / 2 : c.dy + h / 2;
    final backEdge = up ? c.dy + h / 2 : c.dy - h / 2;
    final out = up ? -1.0 : 1.0;

    final paw = Path()..moveTo(c.dx - w / 2, backEdge);
    paw.quadraticBezierTo(c.dx - w / 2 - 2, (backEdge + toeEdge) / 2, c.dx - w / 2, toeEdge - out * 8);
    final toes = [(-w / 2, -w / 6), (-w / 6, w / 6), (w / 6, w / 2)];
    for (final (from, to) in toes) {
      final mid = (from + to) / 2;
      paw.cubicTo(c.dx + from, toeEdge + out * 2, c.dx + mid - 3, toeEdge + out * 4, c.dx + mid, toeEdge + out * 4);
      paw.cubicTo(c.dx + mid + 3, toeEdge + out * 4, c.dx + to, toeEdge + out * 2, c.dx + to, toeEdge - out * 8);
    }
    paw.quadraticBezierTo(c.dx + w / 2 + 2, (backEdge + toeEdge) / 2, c.dx + w / 2, backEdge);
    paw.quadraticBezierTo(c.dx, backEdge - out * 6, c.dx - w / 2, backEdge);
    paw.close();

    canvas.drawPath(
      paw.shift(const Offset(0, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );
    final bounds = Rect.fromCenter(center: c, width: w + 8, height: h + 10);
    canvas.drawPath(
      paw,
      _gradient(
        RadialGradient(
          center: Alignment(flip ? 0.35 : -0.35, up ? -0.4 : -0.6),
          radius: 0.9,
          colors: const [sockLight, sock, Color(0xFF1C130F)],
          stops: const [0, 0.6, 1],
        ),
        bounds,
      ),
    );
    // soft creases between the toes
    final crease = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final dx in [-w / 6, w / 6]) {
      canvas.drawLine(Offset(c.dx + dx, toeEdge + out * 3), Offset(c.dx + dx, toeEdge - out * 7), crease);
    }
    // a few lighter hairs and a rim of light on the knuckles
    final hair = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final random = math.Random(flip ? 11 : 5);
    for (var i = 0; i < 10; i++) {
      final p = Offset(c.dx - w / 3 + random.nextDouble() * w * 2 / 3, c.dy - h / 4 + random.nextDouble() * h / 2);
      canvas.drawLine(p, p + Offset(flip ? 1.2 : -1.2, out * -3), hair);
    }
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - w / 2 + 4, toeEdge - out * 6)
        ..quadraticBezierTo(c.dx, toeEdge + out * 5, c.dx + w / 2 - 4, toeEdge - out * 6),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.13)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(FoxPainter old) =>
      old.pose != pose || old.blink != blink || old.breath != breath || old.layer != layer || old.edgeY != edgeY;
}
