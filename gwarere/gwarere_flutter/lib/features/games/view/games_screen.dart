import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/game_card.dart';
import '../game_catalog.dart';

/// Every game the app has, in one list of cards.
///
/// Tapping a card marks it selected, so you can see at a glance which game is
/// the one on offer. Rooms are still created from Home.
class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key, this.initialGameId = 'npat'});

  /// The game selected when the screen opens.
  final String initialGameId;

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  late String _selectedId;

  @override
  void initState() {
    super.initState();
    final known = gameCatalog.any((game) => game.id == widget.initialGameId);
    _selectedId = known ? widget.initialGameId : gameCatalog.first.id;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            GSpace.md,
            GSpace.md,
            GSpace.md,
            GSpace.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Enter(
                    order: 0,
                    child: Text(
                      'Games',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontFamily: GFonts.rogue,
                      ),
                    ),
                  ),
                  const SizedBox(height: GSpace.xs),
                  Enter(
                    order: 1,
                    child: Text(
                      '${gameCatalog.length} ${gameCatalog.length == 1 ? 'game' : 'games'} to play together',
                      style: GText.body.copyWith(
                        color: ink.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                  const SizedBox(height: GSpace.md),
                  for (final (index, game) in gameCatalog.indexed) ...[
                    Enter(
                      order: 2 + index,
                      child: GameCard(
                        name: game.name,
                        playersLabel: game.playersLabel,
                        character: game.sticker,
                        selected: game.id == _selectedId,
                        onTap: () => setState(() => _selectedId = game.id),
                      ),
                    ),
                    const SizedBox(height: GSpace.sm),
                  ],
                  const SizedBox(height: GSpace.sm),
                  Enter(
                    order: 2 + gameCatalog.length,
                    child: const _MoreOnTheWay(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet note under the list while the next games are still being built.
class _MoreOnTheWay extends StatelessWidget {
  const _MoreOnTheWay();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;

    return Container(
      padding: const EdgeInsets.all(GSpace.md),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(GRadius.card),
      ),
      child: Row(
        children: [
          Icon(
            Icons.hourglass_top_rounded,
            size: 20,
            color: ink.withValues(alpha: 0.55),
          ),
          const SizedBox(width: GSpace.sm),
          Expanded(
            child: Text(
              'More games are on the way',
              style: GText.body.copyWith(color: ink.withValues(alpha: 0.65)),
            ),
          ),
        ],
      ),
    );
  }
}
