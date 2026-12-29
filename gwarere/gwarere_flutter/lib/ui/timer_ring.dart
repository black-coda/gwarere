import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../core/theme.dart';

/// A countdown ring around a character, with the seconds in a small pill
/// underneath. It turns mauve in the last ten seconds.
class TimerRing extends StatelessWidget {
  const TimerRing({
    super.key,
    required this.seconds,
    required this.totalSeconds,
    required this.child,
    this.size = 104,
    this.semanticLabel,
  });

  final int seconds;
  final int totalSeconds;
  final Widget child;
  final double size;

  /// What screen readers say. Defaults to `seconds seconds left`.
  final String? semanticLabel;

  static const int urgentSeconds = 10;

  @override
  Widget build(BuildContext context) {
    final safeSeconds = seconds < 0 ? 0 : seconds;
    final urgent = safeSeconds <= urgentSeconds;
    final color = urgent ? GColors.mauve : GColors.spruce;
    final progress = totalSeconds <= 0
        ? 0.0
        : (safeSeconds / totalSeconds).clamp(0.0, 1.0);
    final stroke = size * 0.085;
    final scaled = MediaQuery.textScalerOf(context).scale(13) / 13;

    return Semantics(
      container: true,
      label: semanticLabel ?? '$safeSeconds seconds left',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size.square(size),
                    painter: _RingPainter(
                      progress: progress,
                      color: color,
                      track: color.withValues(alpha: 0.14),
                      stroke: stroke,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.all(stroke + 4),
                    child: child,
                  ),
                ],
              ),
            ),
            const SizedBox(height: GSpace.xs),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: 10 * scaled,
                vertical: 4 * scaled,
              ),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(GRadius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 14 * scaled,
                    color: GColors.white,
                  ),
                  const SizedBox(width: GSpace.xs),
                  Text(
                    '${safeSeconds}s',
                    style: GText.label.copyWith(
                      color: GColors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            if (urgent) ...[
              const SizedBox(height: GSpace.xs),
              Sticker(
                'time_out',
                size: 30 * scaled,
                blinks: false,
                moves: false,
                border: 0,
                semanticLabel: 'Time is almost up',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.stroke,
  });

  final double progress;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, paint..color = track);
    if (progress <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      paint..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.track != track ||
      oldDelegate.stroke != stroke;
}
