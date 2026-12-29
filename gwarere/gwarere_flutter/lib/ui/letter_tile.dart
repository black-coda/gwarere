import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../core/theme.dart';

/// The round letter as a big rounded sticker card. Tap or swipe it to flip
/// between the letter and the four categories the letter applies to.
class LetterTile extends StatelessWidget {
  const LetterTile({
    super.key,
    required this.letter,
    required this.roundNumber,
    this.size = 224,
  });

  final String letter;
  final int roundNumber;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final face = BoxDecoration(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(GRadius.card),
      border: Border.all(color: GColors.white, width: 4),
      boxShadow: [
        BoxShadow(
          color: GColors.ink.withValues(alpha: 0.16),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    );

    // The card keeps its square shape at every text size: its content scales
    // down together instead of overflowing at 200% text.
    final front = Container(
      width: size,
      height: size,
      decoration: face,
      padding: const EdgeInsets.all(GSpace.md),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'ROUND $roundNumber',
                style: GText.label.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.55),
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: GSpace.md),
              Text(
                letter,
                style: GText.display.copyWith(
                  fontSize: 128,
                  height: 1,
                  color: GColors.spruce,
                ),
              ),
              const SizedBox(height: GSpace.sm),
              Text(
                'Tap to flip',
                style: GText.label.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final back = Container(
      width: size,
      height: size,
      decoration: face,
      padding: const EdgeInsets.all(GSpace.md),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ALL START WITH $letter',
                style: GText.label.copyWith(
                  color: GColors.spruce,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: GSpace.sm),
              for (final category in const [
                ('Name', Icons.person_rounded),
                ('Place', Icons.place_rounded),
                ('Animal', Icons.pets_rounded),
                ('Thing', Icons.category_rounded),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Icon(category.$2, size: 20, color: GColors.spruce),
                      const SizedBox(width: GSpace.sm),
                      Text(category.$1, style: GText.title),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return FlipCard(
      front: front,
      back: back,
      semanticLabel: 'Letter $letter tile',
      frontLabel: 'Showing the letter $letter',
      backLabel: 'Showing the four categories',
    );
  }
}
