import 'dart:async';
import 'dart:math' as m;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// A speech bubble that pops up over the character with a short, needling
/// line about the player, goes away after a few seconds, and comes back
/// every so often.
///
/// The timers live here and are cancelled when the bubble leaves the tree,
/// so a screen that is put away takes its chatter with it. Reduced motion
/// fades the bubble instead of popping it up.
class TeaseBubble extends StatefulWidget {
  const TeaseBubble({
    super.key,
    required this.name,
    this.first = const Duration(seconds: 7),
    this.gap = const Duration(seconds: 11),
    this.hold = const Duration(seconds: 4),
  });

  /// Who the lines are about.
  final String name;

  /// How long after appearing the first line shows.
  final Duration first;

  /// The pause between one line going and the next arriving.
  final Duration gap;

  /// How long a line stays up.
  final Duration hold;

  @override
  State<TeaseBubble> createState() => _TeaseBubbleState();
}

class _TeaseBubbleState extends State<TeaseBubble>
    with SingleTickerProviderStateMixin {
  static const _lines = [
    'Your move, {name}.',
    'Take your time, {name}.',
    'I told them you were good.',
    'Tap me. I dare you, {name}.',
    'No pressure, {name}. Some pressure.',
    'All day, {name}. All day.',
  ];

  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 240),
  );

  final m.Random _random = m.Random();
  Timer? _timer;
  String _line = '';
  bool _up = false;

  @override
  void initState() {
    super.initState();
    _pop.addStatusListener(_settled);
    _after(widget.first, _show);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pop.removeStatusListener(_settled);
    _pop.dispose();
    super.dispose();
  }

  void _after(Duration wait, VoidCallback then) {
    _timer?.cancel();
    _timer = Timer(wait, then);
  }

  void _show() {
    if (!mounted) return;
    setState(() {
      _line = _lines[_random.nextInt(_lines.length)].replaceAll(
        '{name}',
        widget.name,
      );
      _up = true;
    });
    _pop.forward(from: 0);
    _after(widget.hold, _hide);
  }

  void _hide() {
    if (!mounted) return;
    _pop.reverse();
    // A little longer than the gap, so two lines never arrive together.
    _after(widget.gap + Duration(seconds: _random.nextInt(5)), _show);
  }

  void _settled(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && mounted && _up) {
      setState(() => _up = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_up) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final isDark = _isDark(context);
    final face = isDark ? GColors.darkCard : GColors.white;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return AnimatedBuilder(
      animation: _pop,
      builder: (context, child) {
        // Reduced motion still fades: only the pop is taken away.
        final t = _pop.value;
        final scale = reduce ? 1.0 : Curves.easeOutBack.transform(t);
        return Opacity(
          opacity: Curves.easeOut.transform(t).clamp(0.0, 1.0),
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.bottomLeft,
            child: child,
          ),
        );
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: GSpace.md,
              vertical: GSpace.sm,
            ),
            decoration: BoxDecoration(
              color: face,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: GColors.ink.withValues(alpha: isDark ? 0.4 : 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 216),
              child: Text(
                _line,
                style: GText.body.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
          // The tail, pointing back down at whoever is talking.
          Positioned(
            left: 18,
            bottom: -5,
            child: Transform.rotate(
              angle: m.pi / 4,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: face),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;
