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
  const FoxMascot({super.key, required this.pose, this.size = 200, this.shakeKey = 0});

  final FoxPose pose;
  final double size;

  /// Changing it shakes the head once, e.g. after a failed sign-in.
  final int shakeKey;

  @override
  State<FoxMascot> createState() => _FoxMascotState();
}

class _FoxMascotState extends State<FoxMascot> with TickerProviderStateMixin {
  late final _pose = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
  late final _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 160));
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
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
      }
    });
  }

  void _scheduleBlink() {
    _blinkTimer = Timer(Duration(milliseconds: 2500 + _random.nextInt(2500)), () async {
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
    _pose.dispose();
    _blink.dispose();
    _shake.dispose();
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
    return Semantics(
      label: label,
      image: true,
      child: SizedBox(
        width: widget.size,
        height: widget.size * 0.85,
        child: AnimatedBuilder(
          animation: Listenable.merge([_pose, _blink, _shake]),
          builder: (context, _) {
            // a damped side-to-side shake
            final s = _shake.value;
            final shake = s == 0 || s == 1 ? 0.0 : math.sin(s * math.pi * 6) * (1 - s) * 10;
            // resting paws sit below the box; clipping keeps them from spilling onto what follows
            return ClipRect(
              child: Transform.translate(
                offset: Offset(shake, 0),
                child: CustomPaint(
                  painter: FoxPainter(pose: _current, blink: _blink.value),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Draws a red fox on a 200 × 170 grid, scaled to the canvas: shaded fur, black-tipped ears with
/// fluffy insides, amber eyes, a wet nose, a white chest and dark "stocking" paws.
class FoxPainter extends CustomPainter {
  FoxPainter({required this.pose, this.blink = 0});

  final FoxPose pose;
  final double blink;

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
    final scale = math.min(size.width / 200, size.height / 170);
    canvas.save();
    canvas.translate((size.width - 200 * scale) / 2, size.height - 170 * scale);
    canvas.scale(scale);

    final happy = pose.mood.clamp(0.0, 1.0);
    final sad = (-pose.mood).clamp(0.0, 1.0);
    canvas.translate(0, -5 * happy);

    _body(canvas);
    _ear(canvas, left: true, sad: sad);
    _ear(canvas, left: false, sad: sad);
    _head(canvas);
    _eyes(canvas, happy: happy, sad: sad);
    _nose(canvas);
    _mouth(canvas, happy: happy, sad: sad);

    final cover = pose.cover.clamp(0.0, 1.0);
    _paw(canvas, restX: 62, eyeX: 79, amount: cover, flip: false);
    _paw(canvas, restX: 138, eyeX: 121, amount: cover * (1 - 0.6 * pose.peek.clamp(0.0, 1.0)), flip: true);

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
    canvas.translate(100 + dir * 36, 56);
    canvas.rotate(dir * (0.12 + 0.6 * sad));

    final outer = Path()
      ..moveTo(-dir * 10, 10)
      ..quadraticBezierTo(dir * 2, -30, dir * 12, -52)
      ..quadraticBezierTo(dir * 30, -24, dir * 36, 12)
      ..close();
    canvas.drawPath(
      outer,
      _gradient(
        const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [fur, furDeep]),
        const Rect.fromLTRB(-40, -52, 40, 12),
      ),
    );
    // black tip
    canvas.save();
    canvas.clipPath(outer);
    canvas.drawRect(Rect.fromLTRB(-40, -60, 40, -30), _fill(black));
    canvas.drawRect(Rect.fromLTRB(-40, -30, 40, -24), _fill(black.withValues(alpha: 0.35)));
    canvas.restore();
    // dark inner ear with white fluff
    final inner = Path()
      ..moveTo(dir * 0, 8)
      ..quadraticBezierTo(dir * 6, -22, dir * 12, -38)
      ..quadraticBezierTo(dir * 24, -18, dir * 27, 8)
      ..close();
    canvas.drawPath(inner, _fill(const Color(0xFF3A2620)));
    // soft white fluff growing from the base of the ear
    final fluff = Paint()
      ..color = cream.withValues(alpha: 0.85)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final (x, len, bend) in [
      (3.0, 16.0, 3.0),
      (7.0, 22.0, -2.0),
      (11.0, 26.0, 2.0),
      (15.0, 21.0, -3.0),
      (19.0, 24.0, 2.0),
      (23.0, 15.0, -2.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(dir * x, 9)
          ..quadraticBezierTo(dir * (x + bend), 9 - len * 0.6, dir * (x + 4), 9 - len),
        fluff,
      );
    }
    canvas.drawOval(
      Rect.fromCenter(center: Offset(dir * 13, 4), width: 26, height: 12),
      Paint()
        ..color = cream.withValues(alpha: 0.75)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.restore();
  }

  Path get _headShape {
    final head = Path()..moveTo(100, 34);
    head.cubicTo(136, 34, 160, 54, 166, 82);
    // cheek ruff on the right
    _tufts(head, const Offset(166, 82), const Offset(186, 108), count: 3, depth: 5);
    head.cubicTo(170, 116, 150, 138, 122, 146);
    head.quadraticBezierTo(100, 152, 78, 146);
    head.cubicTo(50, 138, 30, 116, 14, 108);
    _tufts(head, const Offset(14, 108), const Offset(34, 82), count: 3, depth: 5);
    head.cubicTo(40, 54, 64, 34, 100, 34);
    head.close();
    return head;
  }

  void _head(Canvas canvas) {
    final head = _headShape;
    // soft shadow on the chest
    canvas.drawPath(
      head.shift(const Offset(0, 5)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      head,
      _gradient(
        const RadialGradient(
          center: Alignment(0, -0.45),
          radius: 0.85,
          colors: [furLight, fur, furDeep],
          stops: [0, 0.55, 1],
        ),
        const Rect.fromLTRB(14, 34, 186, 152),
      ),
    );

    // white cheeks and muzzle sides, tufted along the jaw
    final muzzle = Path()..moveTo(26, 104);
    muzzle.cubicTo(48, 98, 72, 104, 92, 116);
    muzzle.lineTo(108, 116);
    muzzle.cubicTo(128, 104, 152, 98, 174, 104);
    _tufts(muzzle, const Offset(174, 104), const Offset(122, 146), count: 4, depth: 4);
    muzzle.quadraticBezierTo(100, 152, 78, 146);
    _tufts(muzzle, const Offset(78, 146), const Offset(26, 104), count: 4, depth: 4);
    muzzle.close();
    canvas.drawPath(
      muzzle,
      _gradient(
        const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [cream, creamShade]),
        const Rect.fromLTRB(26, 98, 174, 152),
      ),
    );

    // orange bridge of the snout down to the nose
    final bridge = Path()
      ..moveTo(86, 70)
      ..quadraticBezierTo(100, 66, 114, 70)
      ..quadraticBezierTo(110, 100, 106, 114)
      ..lineTo(94, 114)
      ..quadraticBezierTo(90, 100, 86, 70)
      ..close();
    canvas.drawPath(bridge, _fill(furLight.withValues(alpha: 0.55)));

    // fur strokes for texture
    final strand = Paint()
      ..color = furDeep.withValues(alpha: 0.35)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 9; i++) {
      final a = math.pi * (1.15 + i * 0.09);
      final start = Offset(100 + math.cos(a) * 58, 92 + math.sin(a) * 50);
      final end = Offset(100 + math.cos(a) * 48, 92 + math.sin(a) * 41);
      canvas.drawLine(start, end, strand);
    }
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
          ..moveTo(center.dx - dir * 9, center.dy + 5)
          ..quadraticBezierTo(center.dx - dir * 10, center.dy + 9, center.dx - dir * 12, center.dy + 12),
        Paint()
          ..color = const Color(0xFF6A3A22).withValues(alpha: 0.3)
          ..strokeWidth = 2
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
      canvas.drawPath(almond, _fill(black));
      canvas.save();
      canvas.clipPath(almond);
      // the almond clips the iris, so at the ends it slides into the corner of the eye
      final iris = center + Offset(pose.lookX * 6, pose.lookY * 3.5);
      canvas.drawCircle(
        iris,
        7.8,
        _gradient(
          const RadialGradient(colors: [amber, amberDeep], stops: [0.3, 1]),
          Rect.fromCircle(center: iris, radius: 7.8),
        ),
      );
      canvas.drawOval(Rect.fromCenter(center: iris, width: 4.2, height: 9), _fill(black));
      canvas.drawCircle(iris + const Offset(-2.4, -3), 2.1, _fill(Colors.white.withValues(alpha: 0.92)));
      canvas.drawCircle(iris + const Offset(2.6, 2.4), 0.9, _fill(Colors.white.withValues(alpha: 0.6)));
      canvas.restore();
      // dark rim
      canvas.drawPath(
        almond,
        Paint()
          ..color = black
          ..strokeWidth = 1.6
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
    // wet shine
    canvas.drawOval(const Rect.fromLTRB(94, 111, 101, 114), _fill(Colors.white.withValues(alpha: 0.55)));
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

  /// A dark "stocking" paw: rests below the card and rises over an eye.
  void _paw(Canvas canvas, {required double restX, required double eyeX, required double amount, required bool flip}) {
    final y = 200 - (200 - 86) * amount;
    final x = restX + (eyeX - restX) * amount;
    // the foreleg reaches up from below the card, so a raised paw is a long arm, not a floating mitten
    final shoulder = Offset(restX + (flip ? 10 : -10), 250);
    final wrist = Offset(x, y + 30);
    final legShape = Paint()
      ..strokeWidth = 30
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      shoulder + const Offset(0, 3),
      wrist + const Offset(0, 3),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.15)
        ..strokeWidth = 32
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawLine(
      shoulder,
      wrist,
      legShape
        ..shader = LinearGradient(
          begin: flip ? Alignment.centerRight : Alignment.centerLeft,
          end: flip ? Alignment.centerLeft : Alignment.centerRight,
          colors: const [furDeep, fur],
        ).createShader(Rect.fromPoints(shoulder, wrist).inflate(16)),
    );
    // the black sock is longer when the paw is raised
    final sockHeight = 56 + 64 * amount;
    final rect = Rect.fromLTWH(x - 18, y - 30, 36, sockHeight);
    final pawPath = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          rect,
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: const Radius.circular(14),
          bottomRight: const Radius.circular(14),
        ),
      );
    canvas.drawPath(
      pawPath.shift(const Offset(0, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      pawPath,
      _gradient(
        LinearGradient(
          begin: flip ? Alignment.topRight : Alignment.topLeft,
          end: Alignment.bottomCenter,
          colors: const [sockLight, sock],
        ),
        rect,
      ),
    );
    // toes
    final toe = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final dx in [-6.0, 6.0]) {
      canvas.drawLine(Offset(x + dx, rect.top + 4), Offset(x + dx, rect.top + 13), toe);
    }
    // light fur catching the edge
    canvas.drawArc(
      Rect.fromLTWH(rect.left + 3, rect.top + 2, rect.width - 6, 18),
      math.pi * 1.1,
      math.pi * 0.8,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.12)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(FoxPainter old) => old.pose != pose || old.blink != blink;
}
