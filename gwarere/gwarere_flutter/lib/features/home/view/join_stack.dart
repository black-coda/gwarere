import 'dart:math' as m;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../../ui/game_card.dart';
import '../../../ui/game_character.dart';
import '../../games/game_catalog.dart';

/// The deck of games that sits under the Join room button, filling the
/// empty space at the bottom of Home.
///
/// Drag the top card and it tilts with the finger; let go and it springs
/// back to the deck, or keeps going and flies off to deal the next one.
/// Tap it to turn it over and read the one-line rule.
///
/// Reduced motion keeps the deck and the rule, but takes the tilt, the
/// flight and the turn out of it.
class JoinStack extends StatefulWidget {
  const JoinStack({super.key, required this.games});

  /// The games to deal from, in order. The deck wraps, so one game is a
  /// card that always comes back.
  final List<GameEntry> games;

  @override
  State<JoinStack> createState() => _JoinStackState();
}

class _JoinStackState extends State<JoinStack> with TickerProviderStateMixin {
  /// Drives both the spring back to the deck and the flight off it.
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  /// The turn from the front of the card to the back.
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  int _front = 0;
  Offset _drag = Offset.zero;
  double _width = 320;

  /// Where the current motion started and where it is heading, so the
  /// listener only has one interpolation to do.
  double _from = 0, _to = 0;
  bool _flying = false;
  bool _showingBack = false;

  @override
  void initState() {
    super.initState();
    _move.addListener(_step);
    _move.addStatusListener(_landed);
  }

  @override
  void dispose() {
    _move.removeListener(_step);
    _move.removeStatusListener(_landed);
    _move.dispose();
    _turn.dispose();
    super.dispose();
  }

  bool get _reduce => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  // --- drag ---------------------------------------------------------------

  void _onUpdate(DragUpdateDetails d) {
    if (_flying) return;
    _move.stop();
    setState(() => _drag += Offset(d.delta.dx, 0));
  }

  void _onEnd(DragEndDetails d) {
    if (_flying || widget.games.isEmpty) return;
    final velocity = d.velocity.pixelsPerSecond.dx;
    final thrown =
        _drag.dx != 0 &&
        velocity != 0 &&
        velocity.sign == _drag.dx.sign &&
        velocity.abs() > 700;
    if (_drag.dx.abs() > _width * 0.3 || thrown) {
      _flyOff(_drag.dx.sign.toInt());
    } else {
      _springBack(velocity);
    }
  }

  /// Back to the deck on a spring, with the finger's own speed in it.
  void _springBack(double velocity) {
    _from = _drag.dx;
    if (_reduce || _from.abs() < 0.5) {
      setState(() => _drag = Offset.zero);
      return;
    }
    // The card travels `from` to 0 as the simulation runs 0 to 1, so its
    // starting speed has to be the finger's speed divided back out.
    final start = (-velocity / _from).clamp(-8.0, 8.0);
    _flying = false;
    _move.stop();
    _move.value = 0;
    _move.animateWith(SpringSimulation(bouncySpring, 0, 1, start));
  }

  /// Off the side of the screen, then the next card is dealt in.
  void _flyOff(int sign) {
    _from = _drag.dx;
    _to = sign * (_width * 1.5 + 80);
    _flying = true;
    HapticFeedback.mediumImpact();
    _move.stop();
    _move.value = 0;
    if (_reduce) {
      _dealt();
      return;
    }
    _move.forward(from: 0);
  }

  void _step() {
    if (!mounted) return;
    final x = _flying
        ? _from + (_to - _from) * Curves.easeIn.transform(_move.value)
        : _from * (1 - _move.value);
    setState(() => _drag = Offset(x, 0));
  }

  void _landed(AnimationStatus status) {
    if (status == AnimationStatus.completed && _flying) _dealt();
  }

  void _dealt() {
    _flying = false;
    _from = 0;
    _move.stop();
    _move.value = 0;
    setState(() {
      _drag = Offset.zero;
      _front = (_front + 1) % widget.games.length;
      _showingBack = false;
      _turn.value = 0;
    });
  }

  // --- flip ---------------------------------------------------------------

  void _flipCard() {
    if (widget.games.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _showingBack = !_showingBack);
    if (_reduce) {
      _turn.value = _showingBack ? 1 : 0;
      return;
    }
    _turn.animateTo(
      _showingBack ? 1 : 0,
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeInOut,
    );
  }

  // --- paint --------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (widget.games.isEmpty) return const SizedBox.shrink();

    final count = m.min(widget.games.length, 3);
    final reduce = _reduce;
    final game = widget.games[_front % widget.games.length];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth.isFinite) _width = constraints.maxWidth;
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // The cards underneath: their top edges peek above the deck and
            // slide inwards, so it reads as a stack and not as one card.
            for (var depth = count - 1; depth >= 1; depth--)
              Positioned(
                top: -12.0 * depth,
                left: 12.0 * depth,
                right: 12.0 * depth,
                child: IgnorePointer(
                  child: _DeckBack(
                    game: widget.games[(_front + depth) % widget.games.length],
                    depth: depth,
                  ),
                ),
              ),
            Transform.translate(
              offset: Offset(_drag.dx, 0),
              child: Transform.rotate(
                angle: reduce ? 0 : (_drag.dx / _width) * 0.16,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: _flipCard,
                  onHorizontalDragUpdate: _onUpdate,
                  onHorizontalDragEnd: _onEnd,
                  onHorizontalDragCancel: () => _springBack(0),
                  child: Semantics(
                    container: true,
                    button: true,
                    label: _showingBack
                        ? 'Rule for ${game.name}'
                        : '${game.name}, ${game.playersLabel}',
                    hint: 'Double tap to turn the card over',
                    onTap: _flipCard,
                    excludeSemantics: true,
                    child: _turned(
                      front: GameCard(
                        name: game.name,
                        playersLabel: game.playersLabel,
                        character: game.sticker,
                      ),
                      back: _RuleCard(rule: game.rule),
                      reduce: reduce,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// The card on its front and its back, turning on the spot. Both sides
  /// keep their size while they are hidden, so the deck never changes shape
  /// halfway through a turn.
  Widget _turned({
    required Widget front,
    required Widget back,
    required bool reduce,
  }) {
    return AnimatedBuilder(
      animation: _turn,
      builder: (context, child) {
        final yaw = reduce ? (_showingBack ? 1.0 : 0.0) : _turn.value;
        final showingFront = m.cos(yaw * m.pi) >= 0;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0011)
            ..rotateY(yaw * m.pi),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Visibility(
                visible: showingFront,
                maintainState: true,
                maintainAnimation: true,
                maintainSize: true,
                child: front,
              ),
              Visibility(
                visible: !showingFront,
                maintainState: true,
                maintainAnimation: true,
                maintainSize: true,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationY(m.pi),
                  child: back,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A card face-down in the deck: the sticker only, no words, so a game that
/// is not the front one never says its name twice on the screen.
class _DeckBack extends StatelessWidget {
  const _DeckBack({required this.game, required this.depth});

  final GameEntry game;
  final int depth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dim = (0.75 - depth * 0.15).clamp(0.0, 1.0);
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: dim),
        borderRadius: BorderRadius.circular(GRadius.card),
        border: Border.all(color: scheme.onSurface.withValues(alpha: 0.06)),
      ),
      child: Center(
        child: GameCharacter.named(
          character: game.sticker,
          size: 40,
          showShadow: false,
          border: 0,
        ),
      ),
    );
  }
}

/// The other side of the card: how the game goes, in one line.
class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.rule});

  final String rule;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = theme.brightness == Brightness.dark
        ? GColors.darkSpruce
        : GColors.spruce;

    return Container(
      padding: const EdgeInsets.all(GSpace.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(GRadius.card),
        border: Border.all(color: accent.withValues(alpha: 0.3), width: 2),
      ),
      child: Row(
        children: [
          Icon(Icons.rule_rounded, size: 22, color: accent),
          const SizedBox(width: GSpace.sm),
          Expanded(
            child: Text(
              rule,
              style: GText.body.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.35,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
