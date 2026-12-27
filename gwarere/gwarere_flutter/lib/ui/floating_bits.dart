import 'dart:math' as m;

import 'package:material_ui/material_ui.dart';

/// Faint dice and stars drifting slowly behind a screen.
///
/// Put it in a `Positioned.fill` at the back of a Stack: it paints only, and
/// [IgnorePointer] keeps it out of the way of everything above.
///
/// One controller carries every bit, so the background costs a single ticker
/// and asks for no frames at all when it is not on screen. With reduced
/// motion on the bits keep still: the guide says stop floating and bouncing.
class FloatingBits extends StatefulWidget {
  const FloatingBits({super.key, this.count = 11, this.seed = 0x6a09});

  /// How many shapes are in the sky.
  final int count;

  /// The same seed draws the same sky every time.
  final int seed;

  @override
  State<FloatingBits> createState() => _FloatingBitsState();
}

class _FloatingBitsState extends State<FloatingBits>
    with SingleTickerProviderStateMixin {
  /// One lap is two minutes, and every bit climbs a whole number of laps in
  /// that time, so the field wraps without anything jumping.
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(minutes: 2),
  );

  late final List<_Bit> _bits = _makeBits(widget.count, widget.seed);

  @override
  void initState() {
    super.initState();
    // No MediaQuery here: didChangeDependencies runs straight after and is
    // the first place the reduce-motion setting can be read.
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  void _sync() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _drift.stop();
      _drift.value = 0;
    } else if (!_drift.isAnimating) {
      _drift.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _BitsPainter(
            bits: _bits,
            ink: Theme.of(context).colorScheme.onSurface,
            progress: _drift,
          ),
        ),
      ),
    );
  }
}

/// One shape in the sky: where it starts, how big, and how it moves.
class _Bit {
  const _Bit({
    required this.x,
    required this.y,
    required this.size,
    required this.kind,
    required this.alpha,
    required this.laps,
    required this.sway,
    required this.spin,
  });

  final double x, y, size, alpha, sway, spin;

  /// Whole screen heights climbed per lap of the clock.
  final int laps;

  /// 0 dice, 1 star, 2 sparkle.
  final int kind;
}

List<_Bit> _makeBits(int count, int seed) {
  final random = m.Random(seed);
  return List.generate(count, (i) {
    return _Bit(
      x: random.nextDouble(),
      y: random.nextDouble(),
      size: 16 + random.nextDouble() * 24,
      kind: random.nextInt(3),
      alpha: 0.05 + random.nextDouble() * 0.05,
      laps: 1 + random.nextInt(3),
      sway: random.nextDouble() * m.pi * 2,
      spin: (random.nextBool() ? 1 : -1) * (0.06 + random.nextDouble() * 0.1),
    );
  });
}

class _BitsPainter extends CustomPainter {
  const _BitsPainter({
    required this.bits,
    required this.ink,
    required this.progress,
  });

  final List<_Bit> bits;
  final Color ink;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final p = progress.value;
    final turn = p * 2 * m.pi;
    for (final bit in bits) {
      // Up the screen, wrapping at the edges, with a slow side-to-side sway.
      final travel = (bit.y - p * bit.laps) % 1.0;
      final y = (travel < 0 ? travel + 1 : travel) * size.height;
      final x =
          (bit.x + 0.02 * m.sin(turn + bit.sway)).clamp(0.0, 1.0) * size.width;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(bit.spin * turn);
      final paint = Paint()..color = ink.withValues(alpha: bit.alpha);
      switch (bit.kind) {
        case 0:
          _dice(canvas, paint, bit.alpha, bit.size);
        case 1:
          canvas.drawPath(_star(bit.size / 2), paint);
        default:
          canvas.drawPath(_sparkle(bit.size / 2), paint);
      }
      canvas.restore();
    }
  }

  /// A rounded square with five pips, the way a real die is drawn.
  void _dice(Canvas canvas, Paint paint, double alpha, double side) {
    final box = Rect.fromCenter(center: Offset.zero, width: side, height: side);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(side * 0.24)),
      paint,
    );
    final pip = Paint()
      ..color = ink.withValues(alpha: (alpha * 3).clamp(0.0, 1.0));
    final d = side * 0.22;
    for (final o in [
      Offset(-d, -d),
      Offset(d, -d),
      Offset.zero,
      Offset(-d, d),
      Offset(d, d),
    ]) {
      canvas.drawCircle(o, side * 0.075, pip);
    }
  }

  Path _star(double radius) {
    const points = 5;
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : radius * 0.44;
      final a = i * m.pi / points - m.pi / 2;
      final p = Offset(m.cos(a) * r, m.sin(a) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  /// Four tapered rays from the middle: a twinkle.
  Path _sparkle(double radius) {
    final path = Path();
    for (var i = 0; i < 4; i++) {
      final a = i * m.pi / 2;
      final tip = Offset(m.cos(a) * radius, m.sin(a) * radius);
      final left = Offset(
        m.cos(a + 0.4) * radius * 0.2,
        m.sin(a + 0.4) * radius * 0.2,
      );
      final right = Offset(
        m.cos(a - 0.4) * radius * 0.2,
        m.sin(a - 0.4) * radius * 0.2,
      );
      path
        ..moveTo(left.dx, left.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(right.dx, right.dy)
        ..close();
    }
    return path;
  }

  @override
  bool shouldRepaint(_BitsPainter old) =>
      old.progress != progress || old.ink != ink || old.bits != bits;
}
