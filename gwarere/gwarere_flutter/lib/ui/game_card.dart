import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../core/theme.dart';
import 'game_character.dart';

/// A game card, in a rounded white card with a sticker. [onTap] makes it
/// tappable, for the list on the Games screen; without it the card is a plain
/// statement, as on Home.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.name,
    required this.playersLabel,
    this.selected = true,
    this.character = 'pencil',
    this.onTap,
  });

  final String name;
  final String playersLabel;
  final bool selected;

  /// The wobbo sticker drawn at the left of the card.
  final String character;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      container: true,
      button: onTap != null,
      onTap: onTap,
      label: [
        name,
        playersLabel,
        if (selected) 'Selected',
      ].join(', '),
      excludeSemantics: true,
      child: Bouncy(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(GSpace.md),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(GRadius.card),
          ),
          child: Row(
            children: [
              GameCharacter.named(
                character: character,
                size: 32,
                showShadow: true,
                mood: .wave,
              ),
              const SizedBox(width: GSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.titleMedium!.copyWith(
                        fontFamily: GFonts.body,
                      ),
                    ),
                    const SizedBox(height: GSpace.xs),
                    Text(
                      playersLabel,
                      style: GText.body.copyWith(
                        color: scheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Padding(
                  padding: const EdgeInsets.only(left: GSpace.sm),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: GColors.spruce,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 20,
                      color: GColors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
