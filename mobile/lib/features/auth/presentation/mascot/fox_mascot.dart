import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'fox_gaze.dart';

/// What Vori is doing, driven by the sign-in form.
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

  /// Whether a text field Vori reads along (email, name) has focus; the right paw taps along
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
  static const pupil = Size(0.1079, 0.1431);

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
  /// Vori's size); further and it would leave the white of the eye.
  static const pupilReach = 4.5;

  /// How far the eyelid reaches past the eye, as a fraction of the eye's width, to cover its outline.
  /// The outer part fades into the fur around it (see [lidFade]), so the lid has no visible edge.
  static const lidOverhang = 0.34;

  /// Where the eyelid starts to fade, as a fraction of its radius; it is fully opaque inside, well
  /// past the eye's outline.
  static const lidFade = 0.82;

  /// How far down the eye the lids meet when shut (0 its top, 1 its bottom): the upper lid comes down to
  /// here and the lower lid rises to meet it. The lashes sit on the upper lid's edge the whole way.
  static const lidShut = 0.8;

  /// How far the lids come down when Vori is fully happy or sad (0 open, 1 shut). Happy stays light: with
  /// lower lids the drawing reads as sleepy rather than pleased.
  static const happyLid = 0.25;
  static const sadLid = 0.3;

  /// The eyelids for a [mood] from -1 (sad) to 1 (happy).
  static double lidFor(double mood) => math.max(mood.clamp(0.0, 1.0) * happyLid, (-mood).clamp(0.0, 1.0) * sadLid);

  /// Plain fur between the eyes (a fraction of the head's width); the eyelids are cut from there, so
  /// they have the same texture as the fur around them.
  static const lidFurX = 0.47;

  /// How much higher than the eye the lid's fur is taken from (a fraction of the head's height), so its
  /// lower part comes from the forehead and not from the top of the nose.
  static const lidFurLift = 0.07;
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

  /// A card placed over Vori's chin; the paws hold on to its top edge, in front of it.
  final Widget? card;

  /// How far the card reaches up over the head; by default a little under the chin.
  final double? cardOverlap;

  /// Changing it shakes the head once, e.g. after a failed sign-in.
  final int shakeKey;

  @override
  State<FoxMascot> createState() => _FoxMascotState();
}

class _FoxMascotState extends State<FoxMascot> with TickerProviderStateMixin {
  late final _blink = AnimationController(vsync: this);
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

  // a blink as people see it: the lid drops quickly, stays down a moment and lifts more slowly
  static const _blinkClose = Duration(milliseconds: 90);
  static const _blinkHold = Duration(milliseconds: 40);
  static const _blinkOpen = Duration(milliseconds: 170);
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
    _blinkTimer = Timer(Duration(milliseconds: 3000 + _random.nextInt(1000)), _blinkOnce);
  }

  /// One blink; now and then (one in six) a quick second one follows, as people do.
  Future<void> _blinkOnce({bool again = false}) async {
    if (!mounted) {
      return;
    }
    await _blink.animateTo(1, duration: _blinkClose, curve: Curves.easeIn);
    if (!mounted) {
      return;
    }
    _blinkTimer = Timer(_blinkHold, () async {
      if (!mounted) {
        return;
      }
      await _blink.animateBack(0, duration: _blinkOpen, curve: Curves.easeOut);
      if (!mounted) {
        return;
      }
      if (!again && _random.nextInt(6) == 0) {
        _blinkTimer = Timer(const Duration(milliseconds: 120), () => _blinkOnce(again: true));
      } else {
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
    FoxPose(cover: > 0.5, peek: > 0.5) => 'Vori is peeking',
    FoxPose(cover: > 0.5) => 'Vori is covering its eyes',
    FoxPose(mood: > 0.5) => 'Vori is happy',
    FoxPose(mood: < -0.5) => 'Vori is sad',
    _ => 'Vori, the QELVORI mascot',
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
    return _moving(
      h,
      Stack(
        children: [
          Positioned.fill(child: Image.asset('$_assets/fox_head.png', fit: BoxFit.fill)),
          for (final (index, eye) in [FoxLayout.leftEye, FoxLayout.rightEye].indexed)
            ..._eye(w, h, eye, lid: FoxLayout.lidFor(pose.mood), right: index == 1),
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
              // lid and lashes fade in together while the lid starts to move, so neither pops up
              return Opacity(
                opacity: _lidShown(closed),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (bounds) => RadialGradient(
                        colors: const [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
                        stops: const [0, FoxLayout.lidFade, 1],
                        transform: const _FillOval(),
                      ).createShader(bounds),
                      child: ClipPath(
                        clipper: _LidClipper(closed, inset: box.left - lidBox.left),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: -lidBox.left - aside,
                              top: -lidBox.top + FoxLayout.lidFurLift * h,
                              width: w,
                              height: h,
                              child: Image.asset('$_assets/fox_head.png', fit: BoxFit.fill),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // the lashes follow the eye itself, not the larger lid
                    Positioned.fromRect(
                      rect: box.shift(-lidBox.topLeft),
                      child: CustomPaint(painter: _LashPainter(closed)),
                    ),
                  ],
                ),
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

/// A lid's edge across an eye of [size], hinged at the eye's corners (halfway down each side) like a real
/// eyelid: its middle is at [depth] (0 the top of the eye, 1 the bottom). At 0 it is the eye's upper rim,
/// at 1 its lower rim, and in between an arc through both corners.
List<Offset> _lidEdge(Size size, double depth) => [
  for (var i = 0; i <= 24; i++)
    () {
      final u = i / 24 * 2 - 1;
      final half = size.height / 2;
      return Offset((u + 1) / 2 * size.width, half + (depth * size.height - half) * math.sqrt(math.max(0, 1 - u * u)));
    }(),
];

/// Stretches a radial gradient from the circle in its bounds to the oval filling them, so the lid fades
/// evenly toward its edge however tall or wide the eye is.
class _FillOval extends GradientTransform {
  const _FillOval();

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final c = bounds.center;
    final s = bounds.shortestSide;
    return Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(bounds.width / s, bounds.height / s, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
  }
}

/// How visible the lid and its lashes are: they fade in over the first part of a blink.
double _lidShown(double closed) => math.min(1.0, closed / 0.15);

/// The upper lid's edge in an eye of [size]: the eye's upper rim when open, sagging to
/// [FoxLayout.lidShut] when shut. The lashes are drawn on exactly this curve.
List<Offset> _upperLidEdge(Size size, double closed) => _lidEdge(size, closed * FoxLayout.lidShut);

/// Both eyelids: everything above the upper lid's edge and below the lower lid's. The upper lid comes
/// down from the eye's upper rim; the lower lid rises a little from its lower rim and meets it on the
/// lashes when shut, so nothing of the eye is left. The lids' box is the eye grown by [inset] on every side; beside the eye
/// each edge runs straight out.
class _LidClipper extends CustomClipper<Path> {
  const _LidClipper(this.closed, {required this.inset});

  /// 0 open, 1 shut.
  final double closed;
  final double inset;

  @override
  Path getClip(Size size) {
    final eye = Size(size.width - 2 * inset, size.height - 2 * inset);
    Offset inLid(Offset p) => Offset(inset + p.dx, inset + p.dy);
    final upper = [for (final p in _upperLidEdge(eye, closed)) inLid(p)];
    final lower = [for (final p in _lidEdge(eye, 1 - (1 - FoxLayout.lidShut) * closed)) inLid(p)];

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, upper.last.dy);
    for (final p in upper.reversed) {
      path.lineTo(p.dx, p.dy);
    }
    path
      ..lineTo(0, upper.first.dy)
      ..close()
      ..moveTo(0, size.height)
      ..lineTo(0, lower.first.dy);
    for (final p in lower) {
      path.lineTo(p.dx, p.dy);
    }
    return path
      ..lineTo(size.width, lower.last.dy)
      ..lineTo(size.width, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_LidClipper old) => old.closed != closed || old.inset != inset;
}

/// The lashes on the upper lid's edge, with a soft shade where the lid folds over the eye. When shut they
/// are where the two lids meet, so a shut eye reads as a curved line.
class _LashPainter extends CustomPainter {
  const _LashPainter(this.closed);

  final double closed;

  @override
  void paint(Canvas canvas, Size size) {
    final lashes = _upperLidEdge(size, closed);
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
