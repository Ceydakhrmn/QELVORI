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
            return Transform.translate(
              offset: Offset(shake, 0),
              child: CustomPaint(
                painter: FoxPainter(pose: _current, blink: _blink.value),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Draws the fox on a 200 × 170 grid, scaled to the canvas.
class FoxPainter extends CustomPainter {
  FoxPainter({required this.pose, this.blink = 0});

  final FoxPose pose;
  final double blink;

  static const fur = Color(0xFFF26430);
  static const furDark = Color(0xFFD9501E);
  static const cream = Color(0xFFFFF4EC);
  static const ink = Color(0xFF1C1C1E);
  static const scarf = Color(0xFF1C1C1E);
  static const blush = Color(0xFFFF9C8A);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 200, size.height / 170);
    canvas.save();
    canvas.translate((size.width - 200 * scale) / 2, size.height - 170 * scale);
    canvas.scale(scale);

    final happy = pose.mood.clamp(0.0, 1.0);
    final sad = (-pose.mood).clamp(0.0, 1.0);
    // a little hop when happy
    canvas.translate(0, -6 * happy);

    final paint = Paint()..isAntiAlias = true;

    // shoulders and the anthracite scarf, cut off by the form card below
    paint.color = fur;
    canvas.drawRRect(RRect.fromLTRBR(42, 128, 158, 200, const Radius.circular(40)), paint);
    paint.color = scarf;
    final scarfPath = Path()
      ..moveTo(48, 140)
      ..quadraticBezierTo(100, 162, 152, 140)
      ..lineTo(150, 158)
      ..quadraticBezierTo(100, 178, 50, 158)
      ..close();
    canvas.drawPath(scarfPath, paint);
    canvas.drawRRect(RRect.fromLTRBR(112, 152, 132, 190, const Radius.circular(6)), paint);

    // ears; they droop when the fox is sad
    void ear(bool left) {
      final dir = left ? -1.0 : 1.0;
      final base = Offset(100 + dir * 34, 52);
      canvas.save();
      canvas.translate(base.dx, base.dy);
      canvas.rotate(dir * (0.18 + 0.55 * sad));
      final outer = Path()
        ..moveTo(-dir * 6, 6)
        ..lineTo(dir * 14, -48)
        ..lineTo(dir * 34, 10)
        ..close();
      paint.color = fur;
      canvas.drawPath(outer, paint);
      final inner = Path()
        ..moveTo(dir * 4, 2)
        ..lineTo(dir * 14, -34)
        ..lineTo(dir * 25, 6)
        ..close();
      paint.color = ink;
      canvas.drawPath(inner, paint);
      canvas.restore();
    }

    ear(true);
    ear(false);

    // head: a wide rounded shape with cheek tufts
    final head = Path()
      ..moveTo(100, 32)
      ..cubicTo(140, 32, 168, 58, 170, 88)
      ..lineTo(184, 104)
      ..lineTo(164, 108)
      ..cubicTo(154, 132, 128, 146, 100, 146)
      ..cubicTo(72, 146, 46, 132, 36, 108)
      ..lineTo(16, 104)
      ..lineTo(30, 88)
      ..cubicTo(32, 58, 60, 32, 100, 32)
      ..close();
    paint.color = fur;
    canvas.drawPath(head, paint);

    // cream muzzle and cheeks
    final muzzle = Path()
      ..moveTo(28, 98)
      ..cubicTo(52, 96, 74, 104, 100, 120)
      ..cubicTo(126, 104, 148, 96, 172, 98)
      ..cubicTo(160, 128, 132, 144, 100, 144)
      ..cubicTo(68, 144, 40, 128, 28, 98)
      ..close();
    paint.color = cream;
    canvas.drawPath(muzzle, paint);

    // forehead stripe
    paint.color = furDark;
    canvas.drawPath(
      Path()
        ..moveTo(92, 36)
        ..quadraticBezierTo(100, 58, 108, 36)
        ..close(),
      paint,
    );

    // blush when happy
    if (happy > 0) {
      paint.color = blush.withValues(alpha: 0.55 * happy);
      canvas.drawOval(Rect.fromCenter(center: const Offset(58, 112), width: 18, height: 10), paint);
      canvas.drawOval(Rect.fromCenter(center: const Offset(142, 112), width: 18, height: 10), paint);
    }

    // eyes: dark ovals with a moving highlight; closed into arcs when blinking or happy
    final look = Offset(pose.lookX * 5, pose.lookY * 4);
    final openness = (1 - blink) * (1 - 0.85 * happy);
    void eye(double x) {
      final center = Offset(x, 86) + look;
      if (openness < 0.2) {
        final arc = Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(center: center + const Offset(0, 2), width: 16, height: 12),
          math.pi,
          math.pi,
          false,
          arc,
        );
        return;
      }
      paint.color = ink;
      canvas.drawOval(Rect.fromCenter(center: center, width: 15, height: 18 * openness), paint);
      paint.color = Colors.white;
      canvas.drawCircle(center + Offset(-3 + pose.lookX * 1.5, -4 * openness), 3, paint);
    }

    eye(76);
    eye(124);

    // eyebrows tilt when sad
    final brow = Paint()
      ..color = furDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    // the inner ends rise when sad
    canvas.drawLine(Offset(66, 70 + 3 * sad), Offset(84, 70 - 5 * sad), brow);
    canvas.drawLine(Offset(116, 70 - 5 * sad), Offset(134, 70 + 3 * sad), brow);

    // nose
    paint.color = ink;
    canvas.drawPath(
      Path()
        ..moveTo(92, 112)
        ..quadraticBezierTo(100, 108, 108, 112)
        ..quadraticBezierTo(104, 120, 100, 121)
        ..quadraticBezierTo(96, 120, 92, 112)
        ..close(),
      paint,
    );

    // mouth: a smile, a flat line or a frown
    final mouth = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final curve = 4 + 8 * happy - 10 * sad;
    canvas.drawPath(
      Path()
        ..moveTo(88, 128)
        ..quadraticBezierTo(100, 128 + curve, 112, 128),
      mouth,
    );

    // paws: rest below the card, rise over the eyes; the right one lowers to peek
    void paw(double restX, double eyeX, double amount) {
      final y = 196 - (196 - 90) * amount;
      final x = restX + (eyeX - restX) * amount;
      final rect = Rect.fromCenter(center: Offset(x, y), width: 40, height: 46);
      paint.color = fur;
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(20)), paint);
      // a darker paw tip with three toe lines
      paint.color = furDark;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(rect.left, rect.top, rect.width, 18), const Radius.circular(18)),
        paint,
      );
      final toe = Paint()
        ..color = fur
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      for (final dx in [-7.0, 7.0]) {
        canvas.drawLine(Offset(x + dx, rect.top + 3), Offset(x + dx, rect.top + 12), toe);
      }
    }

    final cover = pose.cover.clamp(0.0, 1.0);
    paw(60, 78, cover);
    paw(140, 122, cover * (1 - 0.55 * pose.peek.clamp(0.0, 1.0)));

    canvas.restore();
  }

  @override
  bool shouldRepaint(FoxPainter old) => old.pose != pose || old.blink != blink;
}
