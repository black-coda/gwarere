import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/letter_tile.dart';

/// The round letter: a big sticker card to flip, then the way into the
/// answers. Shown once at the start of each round.
class NpatLetterView extends StatelessWidget {
  const NpatLetterView({
    super.key,
    required this.letter,
    required this.roundNumber,
    required this.live,
    required this.currentCharacter,
    required this.onStart,
  });

  final String letter;
  final int roundNumber;
  final bool live;
  final String currentCharacter;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            GSpace.md,
            GSpace.md,
            GSpace.md,
            GSpace.lg,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - GSpace.xl).clamp(0, 9999),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Round $roundNumber',
                      textAlign: TextAlign.center,
                      style: GText.label.copyWith(
                        color: ink.withValues(alpha: 0.6),
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: GSpace.xs),
                    Text(
                      'Your letter is ready',
                      textAlign: TextAlign.center,
                      style: GText.headline.copyWith(color: ink),
                    ),
                    const SizedBox(height: GSpace.sm),
                    Text(
                      'Tap the card to see the four categories, then write an answer for each that starts with $letter.',
                      textAlign: TextAlign.center,
                      style: GText.body.copyWith(
                        color: ink.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: GSpace.lg),
                    Center(
                      child: LetterTile(
                        key: const ValueKey('letter-tile'),
                        letter: letter,
                        roundNumber: roundNumber,
                      ),
                    ),
                    const SizedBox(height: GSpace.lg),
                    GStickerButton(
                      key: const ValueKey('start-writing-button'),
                      label: 'Start writing',
                      sticker: currentCharacter,
                      onTap: live ? onStart : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
