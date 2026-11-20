import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'fox_gaze.dart';

/// What the fox is doing, driven by the sign-in form.
@immutable
class FoxPose {
  const FoxPose({this.lookX = 0, this.lookY = 0, this.cover = 0, this.peek = 0, this.mood = 0, this.typing = false});

  /// Where the eyes look, from -1 (left/up) to 1 (right/down).
  final double lookX;
  final double lookY;

  /// 1 when both paws cover the eyes (typing a password).
  final double cover;

  /// 1 when one paw is lowered to peek (the password is shown).
  final double peek;

  /// -1 sad, 0 calm, 1 happy.
  final double mood;

  /// Whether a text field the fox reads along (email, name) has focus; the right paw taps along
  /// for as long as it does.
  final bool typing;

  static const idle = FoxPose();

  FoxPose copyWith({double? lookX, double? lookY, double? cover, double? peek, double? mood, bool? typing}) => FoxPose(
    lookX: lookX ?? this.lookX,
    lookY: lookY ?? this.lookY,
    cover: cover ?? this.cover,
    peek: peek ?? this.peek,
    mood: mood ?? this.mood,
    typing: typing ?? this.typing,
  );

  @override
  bool operator ==(Object other) =>
      other is FoxPose &&
      other.lookX == lookX &&
      other.lookY == lookY &&
      other.cover == cover &&
      other.peek == peek &&
      other.mood == mood &&
      other.typing == typing;

  @override
  int get hashCode => Object.hash(lookX, lookY, cover, peek, mood, typing);
}

/// Where the layers sit, as fractions of `fox_head.png` (593 × 545). Measured by `tool/split_fox.py`.
abstract final class FoxLayout {
  static const headAspect = 545 / 593;

  /// Source pixels of the head image; the other layers are drawn at the same scale.
  static const headPixels = 593.0;

  static const leftEye = Rect.fromLTWH(0.3069 - 0.1248 / 2, 0.6367 - 0.1615 / 2, 0.1248, 0.1615);
  static const rightEye = Rect.fromLTWH(0.6324 - 0.1349 / 2, 0.6541 - 0.1670 / 2, 0.1349, 0.1670);
  static const pupil = Size(0.1113, 0.1450);

  /// The arm images in source pixels, and where the paw's middle is inside them.
  static const coverArm = Size(125, 213);
  static const coverPaw = Offset(0.52, 0.27);

  /// Raised paws are drawn a little larger, as they are closer to us, and cover the whole eye.
  static const coverScale = 1.42;

  /// The idle paw image, including the soft shadow baked in below and beside it.
  static const idlePaw = Size(124, 119);

  /// How much of the idle paw rests above the card's top edge; its fading top tucks under the chin.
  static const idlePawAbove = 0.36;

  /// Lifts the idle paws a little more, in logical pixels, so they stay clear of the first field.
  static const idlePawLift = 0.0;

  /// Where the idle paws hold the card, as fractions of the head's width: under the pupils, at the
  /// outer bottom edge of the cheeks.
  static const idleLeftX = 0.27;
  static const idleRightX = 0.68;

  /// Each idle paw moves this many logical pixels further out from there, to the outer bottom edge
  /// of the cheek fur.
  static const idlePawSpread = 11.0;

  /// The left idle paw lies on its side, curled under the left cheek (a sideways "C"), so it has its
  /// own image size and sits a little higher and further out than the right one.
  static const idlePawLeft = Size(127, 112);
  static const idlePawLeftAbove = 0.36;
  static const idlePawLeftLift = 3.0;
  static const idlePawLeftOut = 4.0;

  /// The chin band drawn again in front of the idle paws, from here down to the card's edge (a fraction
  /// of the head's height, below the eyes), so the paws reach out from under the chin.
  static const chinTop = 0.76;

  /// The farthest a pupil moves toward the mouse, in logical pixels for a 220-wide fox (it scales with
  /// the fox's size); further and it would leave the white of the eye.
  static const pupilReach = 4.5;

  /// How far the eyelid reaches past the eye, as a fraction of the eye's width, to cover its outline.
  static const lidOverhang = 0.14;

  /// Plain fur between the eyes (a fraction of the head's width); the eyelids are cut from there, so
  /// they have the same texture as the fur around them.
  static const lidFurX = 0.47;
  static const lash = Color(0xFF4A2A14);
}

const _assets = 'assets/images/fox';

/// QELVORI's fox, built from transparent illustration layers: the head, two pupils that follow the
/// text, the sign-in card, and paws in front of the card. It hides its eyes during the password,
/// peeks when the password is shown, and is happy or sad about the result.
class FoxMascot extends StatefulWidget {
  const FoxMascot({super.key, required this.pose, this.size = 200, this.shakeKey = 0, this.card, this.cardOverlap});

  final FoxPose pose;

  /// The width of the head.
  final double size;

  /// A card placed over the fox's chin; the paws hold on to its top edge, in front of it.
  final Widget? card;

  /// How far the card reaches up over the head; by default a little under the chin.
  final double? cardOverlap;

  /// Changing it shakes the head once, e.g. after a failed sign-in.
  final int shakeKey;

  @override
  State<FoxMascot> createState() => _FoxMascotState();
}

class _FoxMascotState extends State<FoxMascot> with TickerProviderStateMixin {
  late final _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 160));
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  // one breath in and out every three seconds, between 0.99 and 1.01
  late final _breath = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000));
  late final _breathScale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.99, end: 1.01).chain(CurveTween(curve: Curves.easeInOut)), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.01, end: 0.99).chain(CurveTween(curve: Curves.easeInOut)), weight: 1),
  ]).animate(_breath);
  Timer? _blinkTimer;
  Timer? _breathTimer;
  // the right paw taps along while the email field has focus: one swing every 350 ms, back and forth,
  // faded in when the field is focused and out when it is left
  late final _tap = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
  late final _tapAmount = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  final _random = math.Random();

  static const _pose = Duration(milliseconds: 280);
  static const _look = Duration(milliseconds: 120);
  static const _lookBack = Duration(milliseconds: 250);

  // the mouse (or a dragged finger) the eyes follow, when the screen has a FoxGazeArea
  ValueListenable<Offset?>? _gaze;
  Offset? _pointer;
  // whichever moved last leads: the mouse, or the text being typed
  bool _pointerLeads = false;
  bool _lookingBack = false;
  final _headKey = GlobalKey();

  @override
  void initState() {
    super.initState();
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

  // started by a timer each time, so tests can settle between breaths
  void _scheduleBreath() {
    _breathTimer = Timer(const Duration(milliseconds: 50), () async {
      if (!mounted) {
        return;
      }
      await _breath.forward(from: 0);
      if (mounted) {
        _scheduleBreath();
      }
    });
  }

  void _onPointer() {
    final pointer = _gaze?.value;
    setState(() {
      _pointer = pointer;
      _pointerLeads = pointer != null;
      // when the mouse leaves, the eyes glide back over a quarter of a second
      _lookingBack = pointer == null;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final gaze = FoxGaze.maybeOf(context);
    if (gaze != _gaze) {
      _gaze?.removeListener(_onPointer);
      _gaze = gaze?..addListener(_onPointer);
    }
    // load every layer up front, so a paw or the head never pops in late
    for (final name in _layers) {
      precacheImage(AssetImage('$_assets/$name.png'), context);
    }
  }

  static const _layers = [
    'fox_head',
    'fox_pupil',
    'paw_idle_left',
    'paw_idle_right',
    'paw_cover_left',
    'paw_cover_right',
    'paw_peek_right',
  ];

  @override
  void didUpdateWidget(FoxMascot old) {
    super.didUpdateWidget(old);
    final pose = widget.pose;
    if (pose.lookX != old.pose.lookX || pose.lookY != old.pose.lookY) {
      // typing moved the eyes: the text leads until the mouse moves again
      _pointerLeads = false;
      _lookingBack = false;
    }
    final tapping = _shouldTap(widget.pose);
    if (tapping != _shouldTap(old.pose)) {
      tapping ? _startTapping() : _stopTapping();
    }
    if (old.shakeKey != widget.shakeKey) {
      _shake.forward(from: 0);
    }
  }

  static bool _shouldTap(FoxPose pose) => pose.typing && pose.cover < 0.5;

  void _startTapping() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return;
    }
    if (!_tap.isAnimating) {
      _tap.repeat(reverse: true);
    }
    _tapAmount.forward();
  }

  /// Settles the paw back onto the card, then stops the swing.
  void _stopTapping() {
    if (_tapAmount.value == 0) {
      // stopped before the swing even faded in
      _tapAmount.stop();
      _tap
        ..stop()
        ..value = 0;
      return;
    }
    _tapAmount.reverse().then((_) {
      if (mounted && _tapAmount.value == 0) {
        _tap
          ..stop()
          ..value = 0;
      }
    });
  }

  @override
  void dispose() {
    _gaze?.removeListener(_onPointer);
    _blinkTimer?.cancel();
    _breathTimer?.cancel();
    _blink.dispose();
    _shake.dispose();
    _breath.dispose();
    _tap.dispose();
    _tapAmount.dispose();
    super.dispose();
  }

  String get _label => switch (widget.pose) {
    FoxPose(cover: > 0.5, peek: > 0.5) => 'The fox is peeking',
    FoxPose(cover: > 0.5) => 'The fox is covering its eyes',
    FoxPose(mood: > 0.5) => 'The fox is happy',
    FoxPose(mood: < -0.5) => 'The fox is sad',
    _ => 'The QELVORI fox',
  };

  @override
  Widget build(BuildContext context) {
    final w = widget.size;
    final headHeight = w * FoxLayout.headAspect;
    final card = widget.card;
    final head = Semantics(
      label: _label,
      image: true,
      child: SizedBox(key: _headKey, width: w, height: headHeight, child: _head(w, headHeight)),
    );
    if (card == null) {
      return head;
    }
    final overlap = widget.cardOverlap ?? headHeight * 0.075;
    final edge = headHeight - overlap;
    final pose = widget.pose;
    final left = pose.cover.clamp(0.0, 1.0);
    // when the password is shown, the right arm goes back down to the card
    final right = (pose.cover * (1 - pose.peek)).clamp(0.0, 1.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 1-2. the head and its eyes, behind the card
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: headHeight,
          child: Center(child: head),
        ),
        // 3. the card over the chin
        Padding(
          padding: EdgeInsets.only(top: edge),
          child: card,
        ),
        // 4. the paws, in front of the card
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: edge + FoxLayout.idlePaw.height * w / FoxLayout.headPixels,
          child: IgnorePointer(
            child: Center(
              child: SizedBox(
                width: w,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _idlePaw(w, edge, right: false, raised: left),
                    _idlePaw(w, edge, right: true, raised: right, peeking: pose.cover > 0.5),
                    // the chin in front of the paws' tops, moving with the head
                    Positioned(
                      top: 0,
                      left: 0,
                      width: w,
                      height: headHeight,
                      child: ClipRect(
                        clipper: _Band(top: FoxLayout.chinTop * headHeight, bottom: edge),
                        child: _moving(
                          headHeight,
                          Image.asset('$_assets/fox_head.png', fit: BoxFit.fill, key: const ValueKey('fox-chin')),
                        ),
                      ),
                    ),
                    // the arms come up from behind the card, so they are cut off at its edge
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: edge,
                      child: ClipRect(
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            _coverArm(w, headHeight, edge, right: false, raised: left),
                            _coverArm(w, headHeight, edge, right: true, raised: right),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The head with its pupils and eyelids.
  Widget _head(double w, double h) {
    final pose = widget.pose;
    final happy = pose.mood.clamp(0.0, 1.0);
    final sad = (-pose.mood).clamp(0.0, 1.0);
    return _moving(
      h,
      Stack(
        children: [
          Positioned.fill(child: Image.asset('$_assets/fox_head.png', fit: BoxFit.fill)),
          for (final (index, eye) in [FoxLayout.leftEye, FoxLayout.rightEye].indexed)
            ..._eye(w, h, eye, lid: math.max(happy * 0.55, sad * 0.3), right: index == 1),
        ],
      ),
    );
  }

  /// How the head moves: it breathes, hops when happy and shakes when told to. The chin band in front
  /// of the paws uses the same motion, so the two always line up.
  Widget _moving(double h, Widget child) {
    final happy = widget.pose.mood.clamp(0.0, 1.0);
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        final s = _shake.value;
        final shake = s == 0 || s == 1 ? 0.0 : math.sin(s * math.pi * 6) * (1 - s) * 10;
        return Transform.translate(offset: Offset(shake, 0), child: child);
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: happy),
        duration: _pose,
        curve: Curves.easeOutBack,
        builder: (context, hop, child) => Transform.translate(offset: Offset(0, -0.03 * h * hop), child: child),
        child: ScaleTransition(scale: _breathScale, alignment: Alignment.bottomCenter, child: child),
      ),
    );
  }

  /// The pupil's shift toward the mouse, or `null` when this eye does not follow it: no mouse, the text
  /// leads, or a paw covers the eye (both while the password is hidden, only the left one while it is
  /// shown).
  Offset? _pointerGaze(Rect box, double w, {required bool right}) {
    final pointer = _pointer;
    final pose = widget.pose;
    final covered = pose.cover > 0.5 && (pose.peek < 0.5 || !right);
    final head = _headKey.currentContext?.findRenderObject();
    if (!_pointerLeads || pointer == null || covered || head is! RenderBox || !head.hasSize) {
      return null;
    }
    return pupilTowards(head.localToGlobal(box.center), pointer, FoxLayout.pupilReach * w / 220);
  }

  /// One eye: the pupil follows the mouse or the text inside the eye's oval, and the lid comes down to
  /// blink.
  List<Widget> _eye(double w, double h, Rect eye, {required double lid, required bool right}) {
    final pose = widget.pose;
    final box = Rect.fromLTWH(eye.left * w, eye.top * h, eye.width * w, eye.height * h);
    final pupilW = FoxLayout.pupil.width * w;
    final pupilH = FoxLayout.pupil.height * h;
    final pointer = _pointerGaze(box, w, right: right);
    final dx = pointer?.dx ?? pose.lookX.clamp(-1.0, 1.0) * box.width * 0.2;
    final dy = pointer?.dy ?? pose.lookY.clamp(-1.0, 1.0) * box.height * 0.14;
    // the lid reaches a little past the eye, so it also covers the drawn outline around it
    final lidBox = box.inflate(box.width * FoxLayout.lidOverhang);
    return [
      Positioned.fromRect(
        rect: box,
        child: ClipOval(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedPositioned(
                duration: _lookingBack ? _lookBack : _look,
                curve: Curves.easeOut,
                left: (box.width - pupilW) / 2 + dx,
                top: (box.height - pupilH) / 2 + dy,
                width: pupilW,
                height: pupilH,
                child: Image.asset('$_assets/fox_pupil.png', fit: BoxFit.fill),
              ),
            ],
          ),
        ),
      ),
      Positioned.fromRect(
        rect: lidBox,
        child: ClipOval(
          child: AnimatedBuilder(
            animation: _blink,
            builder: (context, _) {
              final closed = math.max(_blink.value, lid);
              if (closed <= 0) {
                return const SizedBox.shrink();
              }
              // the lid is made of the plain fur between the eyes, so it has the same texture
              final aside = FoxLayout.lidFurX * w - lidBox.center.dx;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipPath(
                    clipper: _LidClipper(closed),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: -lidBox.left - aside,
                          top: -lidBox.top,
                          width: w,
                          height: h,
                          child: Image.asset('$_assets/fox_head.png', fit: BoxFit.fill),
                        ),
                      ],
                    ),
                  ),
                  // the lashes follow the eye itself, not the larger lid
                  Positioned.fromRect(
                    rect: box.shift(-lidBox.topLeft),
                    child: CustomPaint(painter: _LashPainter(closed)),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ];
  }

  /// An arm rising from behind the card until its paw covers an eye.
  Widget _coverArm(double w, double h, double edge, {required bool right, required double raised}) {
    final k = w / FoxLayout.headPixels;
    final armW = FoxLayout.coverArm.width * k * FoxLayout.coverScale;
    final armH = FoxLayout.coverArm.height * k * FoxLayout.coverScale;
    final eye = right ? FoxLayout.rightEye : FoxLayout.leftEye;
    final pawX = right ? 1 - FoxLayout.coverPaw.dx : FoxLayout.coverPaw.dx;
    final left = eye.center.dx * w - pawX * armW;
    final top = eye.center.dy * h - FoxLayout.coverPaw.dy * armH;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: raised),
      duration: _pose,
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Positioned(
        left: left,
        // fully lowered, the whole arm is below the card's edge
        top: top + (1 - t) * (edge - top + 4),
        width: armW,
        height: armH,
        child: child!,
      ),
      child: Image.asset('$_assets/paw_cover_${right ? 'right' : 'left'}.png', fit: BoxFit.fill),
    );
  }

  /// A plump paw tip holding the card's top edge: its lower half lies on the card, with a soft contact
  /// shadow where it presses on it.
  Widget _idlePaw(double w, double edge, {required bool right, required double raised, bool peeking = false}) {
    final k = w / FoxLayout.headPixels;
    final size = right ? FoxLayout.idlePaw : FoxLayout.idlePawLeft;
    final pawW = size.width * k;
    final pawH = size.height * k;
    final x = right
        ? FoxLayout.idleRightX * w + FoxLayout.idlePawSpread
        : FoxLayout.idleLeftX * w - FoxLayout.idlePawSpread - FoxLayout.idlePawLeftOut;
    final top = right
        ? edge - FoxLayout.idlePawAbove * pawH - FoxLayout.idlePawLift
        : edge - FoxLayout.idlePawLeftAbove * pawH - FoxLayout.idlePawLeftLift;
    // the right paw presses its toes on the card; the left one lies along the card's top edge
    final contactTop = right ? pawH * 0.7 : edge - top - pawH * 0.02;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final image = Image.asset(
      '$_assets/${right ? (peeking ? 'paw_peek_right' : 'paw_idle_right') : 'paw_idle_left'}.png',
      fit: BoxFit.fill,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(end: raised),
      duration: _pose,
      curve: Curves.easeOut,
      builder: (context, t, child) => Positioned(
        left: x - pawW / 2,
        // lifting off: the paw lets go of the card and slips down behind it
        top: top + t * pawH * 0.6,
        width: pawW,
        height: pawH,
        child: Opacity(opacity: (1 - t * 1.4).clamp(0.0, 1.0), child: child),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // where the paw presses on the card
          Positioned(
            left: pawW * 0.17,
            right: pawW * 0.17,
            top: contactTop,
            height: pawH * 0.14,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.rectangle,
                borderRadius: BorderRadius.all(Radius.elliptical(pawW, pawH)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.45 : 0.2),
                    blurRadius: 7,
                    spreadRadius: -1,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(child: right ? _tapping(image) : image),
        ],
      ),
    );
  }

  /// Swings the paw from its wrist (its top, under the chin) between -8° and +8°, with a small hop at
  /// each end of the swing. Still unless the email field has focus.
  Widget _tapping(Widget paw) => AnimatedBuilder(
    animation: Listenable.merge([_tap, _tapAmount]),
    child: paw,
    builder: (context, child) {
      final amount = Curves.easeInOut.transform(_tapAmount.value);
      if (amount == 0) {
        return child!;
      }
      final swing = Curves.easeInOut.transform(_tap.value) * 2 - 1;
      final hop = -2.5 * swing.abs();
      return Transform.translate(
        offset: Offset(0, hop * amount),
        child: Transform.rotate(
          alignment: Alignment.topCenter,
          angle: swing * 8 * math.pi / 180 * amount,
          child: child,
        ),
      );
    },
  );
}

/// Clips to a horizontal band.
class _Band extends CustomClipper<Rect> {
  const _Band({required this.top, required this.bottom});

  final double top;
  final double bottom;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-size.width, top, size.width * 2, bottom);

  @override
  bool shouldReclip(_Band old) => old.top != top || old.bottom != bottom;
}

/// The curve along the bottom of an eye of [size], scaled from the top: at [depth] 0 it is the top
/// edge, at 1 the bottom rim.
List<Offset> _eyeCurve(Size size, double depth) => [
  for (var i = 0; i <= 24; i++)
    () {
      final u = i / 24 * 2 - 1;
      final bottom = size.height / 2 + size.height / 2 * math.sqrt(math.max(0, 1 - u * u));
      return Offset((u + 1) / 2 * size.width, bottom * depth);
    }(),
];

/// The upper eyelid coming down: everything above a curve that follows the bottom of the eye, so at
/// [closed] = 1 the whole eye is covered.
class _LidClipper extends CustomClipper<Path> {
  const _LidClipper(this.closed);

  /// 0 open, 1 shut.
  final double closed;

  @override
  Path getClip(Size size) {
    // a little past the bottom when shut, so nothing of the eye shows
    final rim = _eyeCurve(size, closed * 1.06);
    final lid = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0);
    for (final p in rim.reversed) {
      lid.lineTo(p.dx, p.dy);
    }
    return lid..close();
  }

  @override
  bool shouldReclip(_LidClipper old) => old.closed != closed;
}

/// The lashes along the lid's edge, with a soft shade where the lid folds over the eye. They stop a
/// little above the bottom, so a shut eye reads as a curved line.
class _LashPainter extends CustomPainter {
  const _LashPainter(this.closed);

  final double closed;

  @override
  void paint(Canvas canvas, Size size) {
    final lashes = _eyeCurve(size, math.min(closed * 1.06, 0.8));
    final line = Path()..moveTo(lashes.first.dx, lashes.first.dy);
    for (final p in lashes.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final width = math.max(1.2, size.width * 0.06);
    canvas.drawPath(
      line.shift(Offset(0, -width)),
      Paint()
        ..color = FoxLayout.lash.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * 2
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, width),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = FoxLayout.lash
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LashPainter old) => old.closed != closed;
}
