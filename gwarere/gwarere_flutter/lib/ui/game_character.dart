import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../core/player_character.dart';
import '../core/theme.dart';

export '../core/player_character.dart'
    show defaultCharacterFor, playerCharacters;

/// The spring from the UI and UX guide, used for drops, bounces and flicks.
const SpringDescription bouncySpring = SpringDescription(
  mass: 1,
  stiffness: 300,
  damping: 18,
);

/// The product moods from the UI and UX guide.
///
/// Wobbo only knows a smaller set of states, so each mood maps onto the
/// closest state plus a motion, and [thinking] and [ready] add a badge above
/// the character instead of inventing a state the drawing does not have.
enum CharacterMood {
  idle,
  wave,
  thinking,
  ready,
  happy,
  wink,
  surprised,
  celebrate,
  asleep,
}

/// Picks the character that belongs to a player who has not picked one. The
/// same player keeps the same character on every screen.
String characterFor(String userId) => defaultCharacterFor(userId);

/// Loads the built-in wobbo drawings. Call once before `runApp` (and in test
/// setup) so the first frame already has its characters.
Future<void> loadGameCharacters() => Stickers.load();

/// The only widget that talks to wobbo. Everything else asks for a
/// [GameCharacter], so the character art and motion can change in one place.
class GameCharacter extends StatefulWidget {
  GameCharacter.forUser({
    super.key,
    required String userId,
    String? character,
    this.size = 96,
    this.mood = CharacterMood.idle,
    this.semanticLabel,
    this.showShadow = true,
    this.still = false,
    this.border = 4,
  }) : userId = userId,
       character = character ?? characterFor(userId);

  const GameCharacter.named({
    super.key,
    required this.character,
    this.size = 96,
    this.mood = CharacterMood.idle,
    this.semanticLabel,
    this.showShadow = true,
    this.still = false,
    this.border = 4,
  }) : userId = null;

  final String? userId;
  final String character;
  final double size;
  final CharacterMood mood;

  /// Keeps the sticker still (no blinking, moves or bob), for example while
  /// the player is typing so the character stays out of the way.
  final bool still;

  /// What screen readers say, such as "Ada, happy". Without a label an
  /// untappable character is treated as decoration.
  final String? semanticLabel;

  /// The white sticker border in dp. Lists use 0 (wobbo rule: lists have no
  /// border and no moves or blinks).
  final double border;

  /// Small inline stickers (like a game icon) skip the soft ground shadow.
  final bool showShadow;

  @override
  State<GameCharacter> createState() => _GameCharacterState();
}

class _GameCharacterState extends State<GameCharacter>
    with SingleTickerProviderStateMixin {
  final StickerController _controller = StickerController();
  late final AnimationController _bob;
  CharacterMood? _appliedMood;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyMood(animate: true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBob();
  }

  @override
  void didUpdateWidget(GameCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) {
      _applyMood(animate: true);
    }
    if (oldWidget.mood != widget.mood || oldWidget.still != widget.still) {
      _syncBob();
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  /// The lobby and Home idle characters bob gently. Reduced motion stops it,
  /// and only idle characters bob: the other moods move through wobbo acts.
  void _syncBob() {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final bob =
        !reduceMotion && !widget.still && widget.mood == CharacterMood.idle;
    if (bob && !_bob.isAnimating) {
      _bob.repeat(reverse: true);
    } else if (!bob && _bob.isAnimating) {
      _bob.stop();
      _bob.value = 0;
    }
  }

  String _wobboState(CharacterMood mood) => switch (mood) {
    CharacterMood.idle => Mood.calm,
    CharacterMood.wave => Mood.happy,
    CharacterMood.thinking => Mood.calm,
    CharacterMood.ready => Mood.happy,
    CharacterMood.happy => Mood.happy,
    CharacterMood.wink => Mood.wink,
    CharacterMood.surprised => Mood.surprised,
    CharacterMood.celebrate => Mood.laugh,
    CharacterMood.asleep => Mood.asleep,
  };

  Act? _wobboAct(CharacterMood mood) => switch (mood) {
    CharacterMood.wave || CharacterMood.ready || CharacterMood.happy => Act.hop,
    CharacterMood.surprised => Act.shake,
    CharacterMood.celebrate => Act.spin,
    CharacterMood.idle ||
    CharacterMood.thinking ||
    CharacterMood.wink ||
    CharacterMood.asleep => null,
  };

  void _applyMood({required bool animate}) {
    if (!mounted || _appliedMood == widget.mood) return;
    _appliedMood = widget.mood;
    if (!animate) return;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final act = _wobboAct(widget.mood);
    if (reduceMotion || widget.still || act == null) return;
    // A wave or cheer should hop once; a surprise wobbles once. The state
    // itself comes from the Sticker's mood property on the same rebuild.
    _controller.play(act);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final still = reduceMotion || widget.still;
    final size = widget.size;

    return AnimatedBuilder(
      animation: _bob,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          0,
          still ? 0 : -3 * Curves.easeInOut.transform(_bob.value),
        ),
        child: child,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (!reduceMotion && widget.showShadow)
              Positioned(
                bottom: size * 0.02,
                child: Container(
                  width: size * 0.54,
                  height: size * 0.1,
                  decoration: BoxDecoration(
                    color: GColors.ink.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.all(
                      Radius.elliptical(size * 0.27, size * 0.05),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: GColors.ink.withValues(alpha: 0.18),
                        blurRadius: size * 0.06,
                      ),
                    ],
                  ),
                ),
              ),
            Sticker(
              widget.character,
              size: size,
              mood: _wobboState(widget.mood),
              controller: _controller,
              border: widget.border,
              borderColor: GColors.white,
              edge: null,
              blinks: !still,
              moves: !still,
              semanticLabel: widget.semanticLabel,
            ),
            if (widget.mood == CharacterMood.thinking)
              _MoodBadge(
                size: size,
                child: Text(
                  '…',
                  style: GText.title.copyWith(height: 0.9, color: GColors.ink),
                ),
              ),
            if (widget.mood == CharacterMood.ready)
              _MoodBadge(
                size: size,
                child: const Icon(
                  Icons.check_rounded,
                  color: GColors.spruce,
                  size: 18,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A small badge above a character whose wobbo drawing has no matching mood.
class _MoodBadge extends StatelessWidget {
  const _MoodBadge({required this.size, required this.child});

  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dimension = (size * 0.3).clamp(24.0, 34.0);
    return Positioned(
      top: size * 0.02,
      right: size * 0.02,
      child: ExcludeSemantics(
        child: Container(
          width: dimension,
          height: dimension,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: GColors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: GColors.ink.withValues(alpha: 0.12),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
