import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Where the pointer is on the screen (global coordinates), or `null` when it has left the window or
/// a finger was lifted. The fox reads it to look at the mouse.
class FoxGaze extends InheritedNotifier<ValueNotifier<Offset?>> {
  const FoxGaze({super.key, required ValueNotifier<Offset?> super.notifier, required super.child});

  static ValueListenable<Offset?>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FoxGaze>()?.notifier;
}

/// Wraps a screen so the fox on it can follow the mouse, or a finger dragged across the screen.
class FoxGazeArea extends StatefulWidget {
  const FoxGazeArea({super.key, required this.child});

  final Widget child;

  @override
  State<FoxGazeArea> createState() => _FoxGazeAreaState();
}

class _FoxGazeAreaState extends State<FoxGazeArea> {
  final _pointer = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _pointer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FoxGaze(
    notifier: _pointer,
    child: MouseRegion(
      opaque: false,
      onHover: (event) => _pointer.value = event.position,
      onExit: (_) => _pointer.value = null,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        // a finger dragged across the screen, or a mouse moved with a button held
        onPointerMove: (event) => _pointer.value = event.position,
        onPointerUp: (event) {
          if (event.kind != PointerDeviceKind.mouse) {
            _pointer.value = null;
          }
        },
        child: widget.child,
      ),
    ),
  );
}

/// How far a pupil moves to look from [eye] toward [pointer]: in the pointer's direction (atan2), more
/// the further away it is, but never more than [maxRadius], so it stays inside the eye.
Offset pupilTowards(Offset eye, Offset pointer, double maxRadius) {
  final d = pointer - eye;
  final distance = d.distance;
  if (distance == 0) {
    return Offset.zero;
  }
  final angle = math.atan2(d.dy, d.dx);
  // close to the eye it only glances; a little further away it looks all the way
  final reach = math.min(maxRadius, distance * 0.08);
  return Offset(math.cos(angle) * reach, math.sin(angle) * reach);
}
