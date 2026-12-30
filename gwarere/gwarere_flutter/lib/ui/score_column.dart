import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../core/theme.dart';
import 'game_character.dart';

/// A round-top score column with the player's character standing on top. It
/// grows as the score counts up in 900 ms, and can be tapped for details.
class ScoreColumn extends StatelessWidget {
  const ScoreColumn({
    super.key,
    required this.userId,
    required this.name,
    required this.score,
    required this.maxScore,
    required this.character,
    required this.color,
    this.roundPoints,
    this.isYou = false,
    this.mood = CharacterMood.idle,
    this.onTap,
    this.barAreaHeight = 196,
  });

  final String userId;
  final String name;
  final int score;

  /// The highest total on the board, used to scale the fill. Zero or less
  /// shows a short resting bar.
  final int maxScore;
  final String character;
  final Color color;

  /// Points earned this round, shown as a small delta when non-zero.
  final int? roundPoints;
  final bool isYou;
  final CharacterMood mood;
  final VoidCallback? onTap;

  /// Height of the column area, including the character standing on it.
  final double barAreaHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final fraction = maxScore <= 0
        ? 0.0
        : (score.clamp(0, maxScore) / maxScore).toDouble();
    const characterSize = 56.0;
    const gap = 4.0;
    const minFill = 14.0;
    final maxFill = (barAreaHeight - characterSize - gap).clamp(minFill, 999.0);
    final target = (minFill + fraction * (maxFill - minFill)).toDouble();
    final delta = roundPoints;
    final label = [
      name,
      if (isYou) 'you',
      '$score points',
      if (delta != null && delta != 0)
        '${signedPointsForLabel(delta)} this round',
      if (onTap != null) 'tap for answers',
    ].join(', ');

    return Semantics(
      container: true,
      button: onTap != null,
      onTap: onTap,
      label: label,
      excludeSemantics: true,
      child: Bouncy(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The role pill sits above the column so it never changes where
            // the bar starts. Hidden copies keep every column the same height.
            Visibility(
              visible: isYou,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: GColors.spruce,
                  borderRadius: BorderRadius.circular(GRadius.pill),
                ),
                child: Text(
                  'You',
                  style: GText.label.copyWith(
                    color: GColors.white,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
            const SizedBox(height: GSpace.xs),
            SizedBox(
              key: ValueKey('score-bar-$userId'),
              height: barAreaHeight,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Positioned.fill(
                    top: characterSize + gap,
                    child: Container(
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(20),
                          bottom: Radius.circular(6),
                        ),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      GameCharacter.forUser(
                        userId: userId,
                        character: character,
                        size: characterSize,
                        mood: mood,
                      ),
                      const SizedBox(height: gap),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: minFill, end: target),
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (context, height, _) => Container(
                          height: height,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(18),
                              bottom: Radius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: GSpace.sm),
            Text(
              '$score',
              textAlign: TextAlign.center,
              style: GText.title.copyWith(
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            Visibility(
              visible: delta != null && delta != 0,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Text(
                '${signedPointsForLabel(delta ?? 0)} this round',
                textAlign: TextAlign.center,
                style: GText.label.copyWith(color: color),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GText.label.copyWith(color: ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// Local copy of the signed-points label so the widget does not depend on a
/// feature file.
String signedPointsForLabel(int points) => points > 0 ? '+$points' : '$points';
