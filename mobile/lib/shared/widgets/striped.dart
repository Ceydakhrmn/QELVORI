import 'package:flutter/material.dart';

/// Diagonal stripes, the pattern used on progress bars and charts.
class StripedPainter extends CustomPainter {
  const StripedPainter({required this.color, this.stripeWidth = 6, this.gap = 6, this.offset = 0});

  final Color color;
  final double stripeWidth;
  final double gap;

  /// Shifts the stripes sideways; animating it makes them move.
  final double offset;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = stripeWidth
      ..style = PaintingStyle.stroke;
    final step = stripeWidth + gap;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var x = -size.height + (offset % step) - step; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(StripedPainter old) =>
      old.color != color || old.offset != offset || old.stripeWidth != stripeWidth || old.gap != gap;
}

/// A rounded box filled with [background] and [stripes].
class StripedBox extends StatelessWidget {
  const StripedBox({super.key, required this.background, required this.stripes, this.radius = 999, this.child});

  final Color background;
  final Color stripes;
  final double radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: background,
        child: CustomPaint(
          painter: StripedPainter(color: stripes),
          child: child,
        ),
      ),
    );
  }
}

/// An indeterminate progress bar with moving stripes, shown while the AI works.
class StripedProgressBar extends StatefulWidget {
  const StripedProgressBar({super.key, required this.color, required this.track, this.height = 10});

  final Color color;
  final Color track;
  final double height;

  @override
  State<StripedProgressBar> createState() => _StripedProgressBarState();
}

class _StripedProgressBarState extends State<StripedProgressBar> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    // a still bar when the system asks for less motion
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
        _controller.repeat();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Working',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.height),
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: ColoredBox(
            color: widget.track,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => CustomPaint(
                painter: StripedPainter(color: widget.color, offset: _controller.value * 12),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
