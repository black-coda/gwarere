import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../core/theme.dart';
import 'game_character.dart';

/// A game card, in a rounded white card with a sticker. [onTap] makes it
/// tappable, for the grid on the Games screen; without it the card is a plain
/// statement, as in the deck on Home.
///
/// Two shapes: the default lays the sticker at the left of a row, which the
/// deck wants. [tile] stands the sticker above the name for the Games
/// screen's two-column grid, where a card is half as wide and centred.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.name,
    required this.playersLabel,
    this.character = 'pencil',
    this.onTap,
    this.tile = false,
  });

  final String name;
  final String playersLabel;

  /// The wobbo sticker drawn on the card.
  final String character;
  final VoidCallback? onTap;

  /// The grid shape: sticker above, name and players label centred under it.
  final bool tile;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      button: onTap != null,
      onTap: onTap,
      label: [name, playersLabel].join(', '),
      excludeSemantics: true,
      child: Bouncy(
        onTap: onTap,
        child: Container(
          padding: tile
              ? const EdgeInsets.symmetric(
                  horizontal: GSpace.sm,
                  vertical: GSpace.md,
                )
              : const EdgeInsets.all(GSpace.md),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(GRadius.card),
          ),
          child: tile ? _tile(context) : _row(context),
        ),
      ),
    );
  }

  /// The grid shape. The card is stretched to the height of its row, so the
  /// content sits in the middle and the name wraps instead of clipping —
  /// which matters when the phone scales text up.
  Widget _tile(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GameCharacter.named(
          character: character,
          size: 56,
          showShadow: true,
          mood: .wave,
        ),
        const SizedBox(height: GSpace.sm),
        Text(
          name,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(fontFamily: GFonts.body),
        ),
        const SizedBox(height: GSpace.xs),
        Text(
          playersLabel,
          textAlign: TextAlign.center,
          style: GText.label.copyWith(
            color: scheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }

  /// The row shape the Home deck uses: sticker left, text right.
  Widget _row(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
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
      ],
    );
  }
}
